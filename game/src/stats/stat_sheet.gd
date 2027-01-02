class_name StatSheet
extends RefCounted
## Base values plus the modifiers on them, grouped by source. Results are always recomputed,
## so removing a source gives back exactly the earlier values.

signal changed

## The base of DAMAGE and SKILL_POWER. Both scale what an attack or a skill does by itself: 1.0 changes nothing.
const UNSCALED: float = 1.0

var rules: StatRules

var _base: Dictionary[StatModifier.Stat, float]
var _sources: Dictionary[StringName, Array] = {}


func _init(base: Dictionary[StatModifier.Stat, float], stat_rules: StatRules = StatRules.new()) -> void:
	_base = base.duplicate()
	rules = stat_rules


## Adds everything a source gives. The same source again replaces its earlier modifiers, so use one
## source per equipment slot: swapping then happens in one step.
func add(source: StringName, modifiers: Array[StatModifier]) -> void:
	var copies: Array[StatModifier] = []
	for modifier: StatModifier in modifiers:
		copies.append(modifier.duplicate())
	_sources[source] = copies
	changed.emit()


func remove(source: StringName) -> void:
	if _sources.erase(source):
		changed.emit()


func value(stat: StatModifier.Stat) -> float:
	var flat_total: float = _base.get(stat, 0.0) + _sum(stat, StatModifier.Kind.FLAT)
	# Limited separately: two negative factors would multiply into a bonus.
	return maxf(0.0, flat_total) * maxf(0.0, 1.0 + _sum(stat, StatModifier.Kind.PERCENT))


## The cooldown in seconds after all reductions. Only percentages count here.
func cooldown(seconds: float) -> float:
	var change: float = _sum(StatModifier.Stat.COOLDOWN, StatModifier.Kind.PERCENT)
	return seconds * (1.0 + maxf(change, -rules.max_cooldown_reduction))


func _sum(stat: StatModifier.Stat, kind: StatModifier.Kind) -> float:
	var total: float = 0.0
	for modifiers: Array[StatModifier] in _sources.values():
		for modifier: StatModifier in modifiers:
			if modifier.stat == stat and modifier.kind == kind:
				total += modifier.amount
	return total
