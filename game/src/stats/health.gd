class_name Health
extends RefCounted
## Current health on top of a stat sheet. A higher maximum never heals by itself, so swapping armour
## cannot be used for healing. Food and upgrades go through add_and_grow() instead.

## Emitted after every change of the current or maximum health. Bars should listen to this, not to the
## stat sheet, which reports before the current health has followed.
signal changed

## Percentages such as 100 * 1.15 land just below the whole number, which rounding down would lose.
const ROUNDING_SLACK: float = 0.0001

var current: int

var _sheet: StatSheet


func _init(sheet: StatSheet) -> void:
	_sheet = sheet
	current = maximum()
	_sheet.changed.connect(_fit_to_maximum)


func maximum() -> int:
	return floori(_sheet.value(StatModifier.Stat.MAX_HEALTH) + ROUNDING_SLACK)


## Adds modifiers whose extra maximum health is also gained as current health.
func add_and_grow(source: StringName, modifiers: Array[StatModifier]) -> void:
	var before: int = maximum()
	_sheet.add(source, modifiers)
	if current > 0:
		current += maxi(0, maximum() - before)
	changed.emit()


## Takes a hit after defence. Returns the health actually lost.
func hit(raw: float) -> int:
	var damage: int = _sheet.rules.damage_after_defence(raw, _sheet.value(StatModifier.Stat.DEFENCE))
	var lost: int = mini(current, damage)
	current -= lost
	changed.emit()
	return lost


## Gives back health up to the maximum. Returns the health actually gained. Never revives the dead.
func heal(amount: int) -> int:
	if current <= 0:
		return 0
	var gained: int = clampi(amount, 0, maximum() - current)
	if gained > 0:
		current += gained
		changed.emit()
	return gained


## Back to the maximum at once.
func refill() -> void:
	current = maximum()
	changed.emit()


## Brings the dead back with this share of the maximum, at least 1. Does nothing to the living.
func revive(share: float) -> void:
	if current > 0:
		return
	current = maxi(1, floori(maximum() * share + ROUNDING_SLACK))
	changed.emit()


func _fit_to_maximum() -> void:
	current = mini(current, maximum())
	changed.emit()
