class_name ItemGenerator
extends RefCounted
## Makes random items. The caller brings the luck, for example RunPlan.room_random(), so the same
## seed gives the same items. Areas count from 0, as in RunPlan.

var _rules: ItemRules


func _init(rules: ItemRules) -> void:
	_rules = rules


## Armor or a rune.
func any(area: int, minimum: ItemRules.Rarity, random: RandomNumberGenerator) -> GameItem:
	if random.randf() < _rules.armor_share:
		return armor(area, minimum, random)
	return rune(area, minimum, random)


func armor(area: int, minimum: ItemRules.Rarity, random: RandomNumberGenerator) -> GameItem:
	return _item(_rules.armor, area, minimum, random)


func rune(area: int, minimum: ItemRules.Rarity, random: RandomNumberGenerator) -> GameItem:
	return _item(_rules.runes, area, minimum, random)


func _item(bases: Array[ItemBase], area: int, minimum: ItemRules.Rarity, random: RandomNumberGenerator) -> GameItem:
	var base: ItemBase = bases[random.randi_range(0, bases.size() - 1)]
	var rarity: ItemRules.Rarity = _rarity(minimum, random)
	var properties: Array[StatModifier] = _properties(_rules.property_counts[rarity], random)
	var effect: LegendaryEffect = null
	if rarity == ItemRules.Rarity.LEGENDARY:
		effect = _rules.legendary_effects[random.randi_range(0, _rules.legendary_effects.size() - 1)]
	return GameItem.new(base, rarity, base.defence * _rules.area_defence[area], properties, effect)


## Leaving out the lower rarities keeps the ratio of the others.
func _rarity(minimum: ItemRules.Rarity, random: RandomNumberGenerator) -> ItemRules.Rarity:
	return (minimum + random.rand_weighted(_rules.rarity_weights.slice(minimum))) as ItemRules.Rarity


func _properties(count: int, random: RandomNumberGenerator) -> Array[StatModifier]:
	var left: Array[StatModifier] = _rules.properties.duplicate()
	var chosen: Array[StatModifier] = []
	for i: int in count:
		chosen.append(left.pop_at(random.randi_range(0, left.size() - 1)))
	return chosen
