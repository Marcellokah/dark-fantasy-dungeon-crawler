class_name CharacterProgress
extends RefCounted
## The lasting progress of one character. Only the XP and the purchases are stored: level and free points
## always follow from them, so they cannot contradict each other. Skills are numbered from 0.

signal changed

## The StatSheet source of the level bonus.
const LEVEL_SOURCE: StringName = &"level"
## Larger JSON numbers are no longer exact.
const _MAX_SAVED_NUMBER: float = 9007199254740992.0

## All XP ever earned, up to what the last level needs.
var total_xp: int:
	get:
		return _total_xp
## How many skills are unlocked, always from the first one on.
var unlocked_skills: int:
	get:
		return _unlocked_skills

var _rules: ProgressionRules
var _total_xp: int = 0
var _unlocked_skills: int = 1
var _owned_variants: Array[bool] = []
var _active_variants: Array[bool] = []


func _init(rules: ProgressionRules) -> void:
	_rules = rules
	_owned_variants.resize(rules.skill_costs.size())
	_active_variants.resize(rules.skill_costs.size())


func level() -> int:
	var result: int = 1
	while result < _rules.max_level and _total_xp >= _rules.xp_for_level(result + 1):
		result += 1
	return result


## XP gathered towards the next level. 0 on the last level.
func xp_in_level() -> int:
	return _total_xp - _rules.xp_for_level(level())


## XP between this level and the next one. 0 on the last level.
func xp_to_next_level() -> int:
	return 0 if level() == _rules.max_level else _rules.level_cost(level())


## Adds XP and returns how many levels it gave. XP beyond the last level is lost.
func gain_xp(amount: int) -> int:
	var gained: int = clampi(amount, 0, _rules.xp_for_level(_rules.max_level) - _total_xp)
	if gained == 0:
		return 0
	var before: int = level()
	_total_xp += gained
	changed.emit()
	return level() - before


## Every skill point received so far, spent ones included.
func earned_points() -> int:
	return (level() - 1) * _rules.points_per_level


## Skill points still to spend.
func free_points() -> int:
	return earned_points() - _spent_points()


func is_unlocked(skill: int) -> bool:
	return skill >= 0 and skill < _unlocked_skills


## Only the next skill in order can be unlocked.
func can_unlock(skill: int) -> bool:
	return skill == _unlocked_skills and skill < _rules.skill_costs.size() and free_points() >= _rules.skill_costs[skill]


## Returns false and changes nothing when the skill cannot be unlocked.
func unlock(skill: int) -> bool:
	if not can_unlock(skill):
		return false
	_unlocked_skills += 1
	changed.emit()
	return true


func has_variant(skill: int) -> bool:
	return is_unlocked(skill) and _owned_variants[skill]


func can_buy_variant(skill: int) -> bool:
	return is_unlocked(skill) and not _owned_variants[skill] and free_points() >= _rules.variant_costs[skill]


## Buys the other variant without switching to it. Returns false and changes nothing when it cannot be bought.
func buy_variant(skill: int) -> bool:
	if not can_buy_variant(skill):
		return false
	_owned_variants[skill] = true
	changed.emit()
	return true


func uses_variant(skill: int) -> bool:
	return has_variant(skill) and _active_variants[skill]


## Switches between the original skill and its variant, for free. Returns false when the variant is not owned.
func use_variant(skill: int, active: bool) -> bool:
	if not has_variant(skill):
		return false
	if _active_variants[skill] != active:
		_active_variants[skill] = active
		changed.emit()
	return true


## What the level adds to the base values. Goes into a StatSheet under LEVEL_SOURCE.
func level_modifiers() -> Array[StatModifier]:
	return [StatModifier.percent(StatModifier.Stat.MAX_HEALTH, (level() - 1) * _rules.health_per_level)]


## Plain data that survives JSON.
func to_dict() -> Dictionary[String, Variant]:
	return {
		"xp": _total_xp,
		"unlocked_skills": _unlocked_skills,
		"owned_variants": _owned_variants.duplicate(),
		"active_variants": _active_variants.duplicate(),
	}


## Rebuilds saved progress, or returns null when the data is damaged or impossible under the rules.
static func from_dict(data: Dictionary, rules: ProgressionRules) -> CharacterProgress:
	var xp: int = _whole_number(data.get("xp"))
	var unlocked: int = _whole_number(data.get("unlocked_skills"))
	var skill_count: int = rules.skill_costs.size()
	if xp < 0 or unlocked < 1 or unlocked > skill_count:
		return null
	var progress: CharacterProgress = CharacterProgress.new(rules)
	progress._total_xp = mini(xp, rules.xp_for_level(rules.max_level))
	progress._unlocked_skills = unlocked
	if not _read_flags(data.get("owned_variants"), progress._owned_variants) \
			or not _read_flags(data.get("active_variants"), progress._active_variants):
		return null
	for skill: int in skill_count:
		if progress._owned_variants[skill] and not progress.is_unlocked(skill):
			return null
		if progress._active_variants[skill] and not progress._owned_variants[skill]:
			return null
	return progress if progress.free_points() >= 0 else null


func _spent_points() -> int:
	var spent: int = 0
	for skill: int in _rules.skill_costs.size():
		if skill > 0 and is_unlocked(skill):
			spent += _rules.skill_costs[skill]
		if _owned_variants[skill]:
			spent += _rules.variant_costs[skill]
	return spent


## JSON turns every number into a float. Returns -1 for anything that is not a whole number from 0 up.
static func _whole_number(value: Variant) -> int:
	if value is int:
		return maxi(-1, value)
	if value is float and value >= 0.0 and value <= _MAX_SAVED_NUMBER and value == floorf(value):
		return int(value)
	return -1


## Copies the saved flags into target. Returns false when they are not exactly as many booleans.
static func _read_flags(value: Variant, target: Array[bool]) -> bool:
	if not value is Array or value.size() != target.size():
		return false
	for i: int in target.size():
		if not value[i] is bool:
			return false
		target[i] = value[i]
	return true
