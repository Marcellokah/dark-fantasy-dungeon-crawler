class_name StatModifier
extends Resource
## One bonus or penalty to one stat. Armour, runes, food, potions and upgrades all consist of these.

enum Stat { MAX_HEALTH, MAX_STAMINA, STAMINA_REGEN, DEFENCE, DAMAGE, SKILL_POWER, COOLDOWN }
## FLAT is added to the base value, PERCENT scales the result. 0.1 means +10%.
enum Kind { FLAT, PERCENT }

@export var stat: Stat = Stat.MAX_HEALTH
@export var kind: Kind = Kind.PERCENT
@export var amount: float = 0.0


static func flat(target: Stat, value: float) -> StatModifier:
	return _create(target, Kind.FLAT, value)


static func percent(target: Stat, value: float) -> StatModifier:
	return _create(target, Kind.PERCENT, value)


static func _create(target: Stat, modifier_kind: Kind, value: float) -> StatModifier:
	var modifier: StatModifier = StatModifier.new()
	modifier.stat = target
	modifier.kind = modifier_kind
	modifier.amount = value
	return modifier
