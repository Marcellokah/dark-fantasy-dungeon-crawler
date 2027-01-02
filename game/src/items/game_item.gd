class_name GameItem
extends RefCounted
## One found item. It never changes after it was made.

const RARITY_NAMES: Dictionary[ItemRules.Rarity, String] = {
	ItemRules.Rarity.COMMON: "Common",
	ItemRules.Rarity.UNCOMMON: "Uncommon",
	ItemRules.Rarity.RARE: "Rare",
	ItemRules.Rarity.LEGENDARY: "Legendary",
}
const STAT_NAMES: Dictionary[StatModifier.Stat, String] = {
	StatModifier.Stat.MAX_HEALTH: "Max Health",
	StatModifier.Stat.MAX_STAMINA: "Max Stamina",
	StatModifier.Stat.STAMINA_REGEN: "Stamina Recovery",
	StatModifier.Stat.DEFENCE: "Defence",
	StatModifier.Stat.DAMAGE: "Damage",
	StatModifier.Stat.SKILL_POWER: "Skill Power",
	StatModifier.Stat.COOLDOWN: "Skill Cooldown",
}

var base: ItemBase
var rarity: ItemRules.Rarity
## Already multiplied for the area where the item was found.
var defence: float
var properties: Array[StatModifier]
## Only legendary items have one.
var legendary: LegendaryEffect


func _init(item_base: ItemBase, item_rarity: ItemRules.Rarity, item_defence: float = 0.0,
		item_properties: Array[StatModifier] = [], effect: LegendaryEffect = null) -> void:
	base = item_base
	rarity = item_rarity
	defence = item_defence
	properties = item_properties
	legendary = effect


func is_rune() -> bool:
	return base.kind == ItemBase.Kind.RUNE


func rarity_name() -> String:
	return RARITY_NAMES[rarity]


## Everything the item gives while worn, for StatSheet.add().
func modifiers() -> Array[StatModifier]:
	var all: Array[StatModifier] = []
	if defence > 0.0:
		all.append(StatModifier.flat(StatModifier.Stat.DEFENCE, defence))
	all.append_array(properties)
	return all


## The same as modifiers(), for the player to read.
func property_lines() -> Array[String]:
	var lines: Array[String] = []
	for modifier: StatModifier in modifiers():
		lines.append(modifier_text(modifier))
	return lines


## For example "+8% Damage" or "+6 Defence".
static func modifier_text(modifier: StatModifier) -> String:
	if modifier.kind == StatModifier.Kind.PERCENT:
		return "%+d%% %s" % [roundi(modifier.amount * 100.0), STAT_NAMES[modifier.stat]]
	return "%+d %s" % [roundi(modifier.amount), STAT_NAMES[modifier.stat]]
