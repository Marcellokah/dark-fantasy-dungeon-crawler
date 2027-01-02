extends GdUnitTestSuite
## Criteria 19, 22 and 26 of docs/specs/002-progression.md, and the other rules of random items.

const RULES: ItemRules = preload("res://src/items/item_rules.tres")
const RUN_RULES: RunRules = preload("res://src/run/run_rules.tres")
const DOOR_RULES: DoorRules = preload("res://src/run/door_rules.tres")
const COMMON: ItemRules.Rarity = ItemRules.Rarity.COMMON
const UNCOMMON: ItemRules.Rarity = ItemRules.Rarity.UNCOMMON
const RARE: ItemRules.Rarity = ItemRules.Rarity.RARE
const LEGENDARY: ItemRules.Rarity = ItemRules.Rarity.LEGENDARY
const HELMET: ItemBase.Kind = ItemBase.Kind.HELMET
const CHESTPLATE: ItemBase.Kind = ItemBase.Kind.CHESTPLATE
const LEGGINGS: ItemBase.Kind = ItemBase.Kind.LEGGINGS
const BOOTS: ItemBase.Kind = ItemBase.Kind.BOOTS
const RUNE: ItemBase.Kind = ItemBase.Kind.RUNE
const COUNT: int = 10000


func test_rarities_of_ten_thousand_items() -> void:
	_assert_shares(COMMON, {COMMON: 0.6, UNCOMMON: 0.25, RARE: 0.12, LEGENDARY: 0.03})


func test_rarities_of_items_that_are_at_least_uncommon() -> void:
	_assert_shares(UNCOMMON, {UNCOMMON: 0.625, RARE: 0.3, LEGENDARY: 0.075})


func test_rarities_of_items_that_are_at_least_rare() -> void:
	_assert_shares(RARE, {RARE: 0.8, LEGENDARY: 0.2})


func test_rarities_hold_for_armor_and_for_runes() -> void:
	var generator: ItemGenerator = _generator()
	var random: RandomNumberGenerator = _random(7)
	var armor: Array[GameItem] = []
	var runes: Array[GameItem] = []
	for i: int in COUNT:
		armor.append(generator.armor(0, RARE, random))
		runes.append(generator.rune(0, UNCOMMON, random))
	_assert_close(_shares(armor, _rarity), {RARE: 0.8, LEGENDARY: 0.2})
	_assert_close(_shares(runes, _rarity), {UNCOMMON: 0.625, RARE: 0.3, LEGENDARY: 0.075})


func test_seventy_percent_is_armor_and_every_base_is_equally_likely() -> void:
	var items: Array[GameItem] = _items(COMMON)
	_assert_close(_shares(items, func(item: GameItem) -> bool: return item.is_rune()), {false: 0.7, true: 0.3})
	var armor: Array[GameItem] = items.filter(func(item: GameItem) -> bool: return not item.is_rune())
	_assert_close(_shares(armor, _kind), {HELMET: 0.25, CHESTPLATE: 0.25, LEGGINGS: 0.25, BOOTS: 0.25})
	var runes: Array[GameItem] = items.filter(func(item: GameItem) -> bool: return item.is_rune())
	var expected: Dictionary = {}
	for rune: ItemBase in RULES.runes:
		expected[rune.id] = 1.0 / RULES.runes.size()
	_assert_close(_shares(runes, _id), expected, 0.03)
	# The doors promise armor or a rune with the same chance.
	assert_float(RULES.armor_share).is_equal(DOOR_RULES.armor_share)


func test_armor_and_rune_give_only_what_was_asked() -> void:
	var generator: ItemGenerator = _generator()
	var random: RandomNumberGenerator = _random(3)
	for i: int in 500:
		assert_bool(generator.armor(0, COMMON, random).is_rune()).is_false()
		assert_bool(generator.rune(0, COMMON, random).is_rune()).is_true()


func test_rarity_sets_the_number_of_properties() -> void:
	var counts: Dictionary[ItemRules.Rarity, int] = {COMMON: 0, UNCOMMON: 1, RARE: 2, LEGENDARY: 2}
	for item: GameItem in _items(COMMON):
		assert_int(item.properties.size()).is_equal(counts[item.rarity])
		assert_bool(item.legendary != null).is_equal(item.rarity == LEGENDARY)
		if item.properties.size() == 2:
			assert_int(item.properties[0].stat).is_not_equal(item.properties[1].stat)


func test_every_property_and_effect_is_equally_likely() -> void:
	var items: Array[GameItem] = _items(LEGENDARY)
	var properties: Dictionary = {}
	var effects: Dictionary = {}
	for property: StatModifier in RULES.properties:
		properties[property.stat] = 1.0 / RULES.properties.size()
	for effect: LegendaryEffect in RULES.legendary_effects:
		effects[effect.id] = 1.0 / RULES.legendary_effects.size()
	_assert_close(_shares(items, _property.bind(0)), properties)
	_assert_close(_shares(items, _property.bind(1)), properties)
	_assert_close(_shares(items, _effect), effects)


func test_properties_are_big_percentages() -> void:
	assert_int(RULES.properties.size()).is_greater_equal(2)
	var stats: Dictionary[StatModifier.Stat, bool] = {}
	for property: StatModifier in RULES.properties:
		stats[property.stat] = true
		assert_int(property.kind).is_equal(StatModifier.Kind.PERCENT)
		assert_float(absf(property.amount)).is_greater_equal(0.08)
		# Only a cooldown is better when lower.
		assert_bool(property.amount < 0.0).is_equal(property.stat == StatModifier.Stat.COOLDOWN)
	assert_int(stats.size()).is_equal(RULES.properties.size())


func test_defence_grows_with_the_area() -> void:
	var expected: Array[Dictionary] = [
		{HELMET: 6.0, CHESTPLATE: 12.0, LEGGINGS: 8.0, BOOTS: 4.0},
		{HELMET: 9.0, CHESTPLATE: 18.0, LEGGINGS: 12.0, BOOTS: 6.0},
		{HELMET: 12.0, CHESTPLATE: 24.0, LEGGINGS: 16.0, BOOTS: 8.0},
	]
	var random: RandomNumberGenerator = _random(4)
	for area: int in RunRules.AREAS:
		var seen: Dictionary[ItemBase.Kind, float] = {}
		for i: int in 200:
			var item: GameItem = _generator().armor(area, COMMON, random)
			seen[item.base.kind] = item.defence
		assert_dict(seen).is_equal(expected[area])
		assert_float(_generator().rune(area, COMMON, random).defence).is_equal(0.0)


func test_items_work_through_the_stat_sheet() -> void:
	# A full common set takes 23% off in the first area and 37.5% in the third.
	var left: Array[int] = [77, 0, 63]
	for area: int in [0, 2]:
		var sheet: StatSheet = StatSheet.new({})
		for base: ItemBase in RULES.armor:
			sheet.add(base.id, GameItem.new(base, COMMON, base.defence * RULES.area_defence[area]).modifiers())
		var damage: int = sheet.rules.damage_after_defence(100.0, sheet.value(StatModifier.Stat.DEFENCE))
		assert_int(damage).is_equal(left[area])
	var bonus: StatModifier = StatModifier.percent(StatModifier.Stat.DAMAGE, 0.08)
	var rare: GameItem = GameItem.new(RULES.armor[0], RARE, 6.0, [bonus])
	var worn: StatSheet = StatSheet.new({StatModifier.Stat.DAMAGE: 100.0})
	worn.add(&"helmet", rare.modifiers())
	assert_float(worn.value(StatModifier.Stat.DEFENCE)).is_equal(6.0)
	assert_float(worn.value(StatModifier.Stat.DAMAGE)).is_equal_approx(108.0, 0.0001)
	# Asking twice must not pile up bonuses on the item.
	assert_int(rare.modifiers().size()).is_equal(2)
	assert_int(rare.properties.size()).is_equal(1)


func test_sizes_in_the_grid() -> void:
	var sizes: Dictionary[ItemBase.Kind, Vector2i] = {}
	for base: ItemBase in RULES.armor + RULES.runes:
		sizes[base.kind] = base.size
		if base.kind == RUNE:
			assert_vector(base.size).is_equal(Vector2i(1, 1))
	assert_dict(sizes).is_equal({HELMET: Vector2i(2, 2), CHESTPLATE: Vector2i(2, 3),
		LEGGINGS: Vector2i(2, 3), BOOTS: Vector2i(2, 2), RUNE: Vector2i(1, 1)})


func test_the_same_seed_gives_the_same_items() -> void:
	var first: RandomNumberGenerator = _random(99)
	var second: RandomNumberGenerator = _random(99)
	var texts: Dictionary[String, bool] = {}
	for i: int in 300:
		var text: String = _text(_generator().any(1, UNCOMMON, first))
		assert_str(_text(_generator().any(1, UNCOMMON, second))).is_equal(text)
		texts[text] = true
	assert_int(texts.size()).is_greater(50)


func test_draws_do_not_depend_on_each_other() -> void:
	# Every item gets its own luck, as the rooms of a run will give it.
	var items: Array[GameItem] = []
	for run_seed: int in COUNT:
		var random: RandomNumberGenerator = RunPlan.new(RUN_RULES, run_seed).room_random(0, 1, 0, &"item")
		items.append(_generator().armor(0, RARE, random))
	_assert_independent(items, _rarity, _id)
	_assert_independent(items, _rarity, _property.bind(0))
	_assert_independent(items, _id, _property.bind(0))
	_assert_independent(items, _id, _property.bind(1))
	items.clear()
	for run_seed: int in COUNT:
		var random: RandomNumberGenerator = RunPlan.new(RUN_RULES, run_seed).room_random(0, 1, 0, &"item")
		items.append(_generator().any(0, LEGENDARY, random))
	_assert_independent(items, _effect, _property.bind(0))
	_assert_independent(items, _effect, _property.bind(1))
	_assert_independent(items, _effect, func(item: GameItem) -> bool: return item.is_rune())
	var runes: Array[GameItem] = items.filter(func(item: GameItem) -> bool: return item.is_rune())
	_assert_independent(runes, _id, _property.bind(0))
	_assert_independent(runes, _id, _effect)
	var pairs: Dictionary[String, bool] = {}
	for item: GameItem in items:
		pairs["%d %d" % [item.properties[0].stat, item.properties[1].stat]] = true
	assert_int(pairs.size()).is_equal(RULES.properties.size() * (RULES.properties.size() - 1))


func test_kind_and_rarity_do_not_depend_on_each_other() -> void:
	var items: Array[GameItem] = []
	for run_seed: int in COUNT:
		var random: RandomNumberGenerator = RunPlan.new(RUN_RULES, run_seed).room_random(0, 1, 0, &"item")
		items.append(_generator().any(0, UNCOMMON, random))
	var is_rune: Callable = func(item: GameItem) -> bool: return item.is_rune()
	_assert_close(_shares(items.filter(is_rune), _rarity), {UNCOMMON: 0.625, RARE: 0.3, LEGENDARY: 0.075}, 0.03)


func test_english_names_of_the_table() -> void:
	var names: Dictionary[ItemBase.Kind, String] = {}
	for base: ItemBase in RULES.armor:
		names[base.kind] = base.display_name
	assert_dict(names).is_equal({HELMET: "Helmet", CHESTPLATE: "Chestplate", LEGGINGS: "Leggings", BOOTS: "Boots"})
	for rune: ItemBase in RULES.runes:
		assert_int(rune.kind).is_equal(RUNE)
		assert_str(rune.display_name).starts_with("Rune of ")
	var rarities: Array[String] = []
	for rarity: ItemRules.Rarity in [COMMON, UNCOMMON, RARE, LEGENDARY]:
		rarities.append(GameItem.new(RULES.armor[0], rarity).rarity_name())
	assert_array(rarities).is_equal(["Common", "Uncommon", "Rare", "Legendary"])


func test_every_text_is_filled_in_and_plain_english() -> void:
	var texts: Array[String] = []
	var ids: Array[StringName] = []
	for base: ItemBase in RULES.armor + RULES.runes:
		ids.append(base.id)
		texts.append(base.display_name)
		# Armor explains itself with its defence, a rune needs words.
		assert_bool(base.description.is_empty()).is_equal(base.kind != RUNE)
		if base.kind == RUNE:
			texts.append(base.description)
	for effect: LegendaryEffect in RULES.legendary_effects:
		ids.append(effect.id)
		texts.append_array([effect.display_name, effect.description])
	for stat: StatModifier.Stat in StatModifier.Stat.values():
		texts.append(GameItem.modifier_text(StatModifier.percent(stat, 0.1)).trim_prefix("+10% "))
	for text: String in texts:
		assert_str(text).is_not_empty()
		assert_int(text.to_utf8_buffer().size()).is_equal(text.length())
	var unique: Dictionary[StringName, bool] = {}
	for id: StringName in ids:
		assert_str(id).is_not_empty()
		unique[id] = true
	assert_int(unique.size()).is_equal(ids.size())


func test_property_lines() -> void:
	var item: GameItem = GameItem.new(RULES.armor[0], RARE, 9.0, [
		StatModifier.percent(StatModifier.Stat.DAMAGE, 0.08),
		StatModifier.percent(StatModifier.Stat.COOLDOWN, -0.1),
	])
	assert_array(item.property_lines()).is_equal(["+9 Defence", "+8% Damage", "-10% Skill Cooldown"])
	assert_array(GameItem.new(RULES.runes[0], COMMON).property_lines()).is_empty()


func _generator() -> ItemGenerator:
	return ItemGenerator.new(RULES)


func _random(item_seed: int) -> RandomNumberGenerator:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = item_seed
	return random


func _items(minimum: ItemRules.Rarity) -> Array[GameItem]:
	var random: RandomNumberGenerator = _random(12)
	var items: Array[GameItem] = []
	for i: int in COUNT:
		items.append(_generator().any(0, minimum, random))
	return items


func _rarity(item: GameItem) -> ItemRules.Rarity:
	return item.rarity


func _kind(item: GameItem) -> ItemBase.Kind:
	return item.base.kind


func _id(item: GameItem) -> StringName:
	return item.base.id


func _property(item: GameItem, index: int) -> StatModifier.Stat:
	return item.properties[index].stat


func _effect(item: GameItem) -> StringName:
	return item.legendary.id


func _shares(items: Array[GameItem], feature: Callable) -> Dictionary:
	var shares: Dictionary = {}
	for item: GameItem in items:
		var key: Variant = feature.call(item)
		shares[key] = shares.get(key, 0.0) + 1.0 / items.size()
	return shares


func _assert_shares(minimum: ItemRules.Rarity, expected: Dictionary) -> void:
	_assert_close(_shares(_items(minimum), _rarity), expected)


func _assert_close(shares: Dictionary, expected: Dictionary, tolerance: float = 0.015) -> void:
	assert_array(shares.keys()).contains_exactly_in_any_order(expected.keys())
	for key: Variant in expected:
		assert_float(shares.get(key, 0.0)).is_equal_approx(expected[key], tolerance)


## Each combination happens as often as its two halves together suggest.
func _assert_independent(items: Array[GameItem], first: Callable, second: Callable) -> void:
	var firsts: Dictionary = _shares(items, first)
	var seconds: Dictionary = _shares(items, second)
	var both: Dictionary = _shares(items, func(item: GameItem) -> Array: return [first.call(item), second.call(item)])
	for a: Variant in firsts:
		for b: Variant in seconds:
			assert_float(both.get([a, b], 0.0)).is_equal_approx(firsts[a] * seconds[b], 0.015)


func _text(item: GameItem) -> String:
	var effect: StringName = item.legendary.id if item.legendary else &""
	return "%s %d %s %s" % [item.base.id, item.rarity, item.property_lines(), effect]
