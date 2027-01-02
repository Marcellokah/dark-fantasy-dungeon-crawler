extends GdUnitTestSuite
## Criteria 1, 21 and 23 of docs/specs/002-progression.md for a single player of a run.

const LEVEL: String = "res://scenes/main.tscn"
const MAX_HEALTH: StatModifier.Stat = StatModifier.Stat.MAX_HEALTH
const DAMAGE: StatModifier.Stat = StatModifier.Stat.DAMAGE

var _healing: Plant = RunPlayer.BREWING.plant(&"bloodmoss")
var _ashroot: Plant = RunPlayer.BREWING.plant(&"ashroot")
var _lasting: LastingProgress
var _player: RunPlayer


func before_test() -> void:
	_lasting = LastingProgress.new(LEVEL)
	_player = RunPlayer.new(_lasting, &"paladin", &"sword_and_shield")


func _item(kind: ItemBase.Kind, properties: Array[StatModifier] = []) -> GameItem:
	var base: ItemBase = ItemBase.new()
	base.kind = kind
	return GameItem.new(base, ItemRules.Rarity.COMMON, 6.0, properties)


func test_starts_with_the_values_of_the_character() -> void:
	for data: CharacterData in LastingProgress.ROSTER.characters:
		var player: RunPlayer = RunPlayer.new(_lasting, data.id, data.weapons[0].id)
		assert_int(player.health.maximum()).is_equal(int(data.base_health))
		assert_int(player.health.current).is_equal(int(data.base_health))
		assert_float(player.sheet.value(StatModifier.Stat.MAX_STAMINA)).is_equal(data.base_stamina)
		assert_float(player.sheet.value(StatModifier.Stat.STAMINA_REGEN)).is_equal(40.0)
		assert_float(player.sheet.value(StatModifier.Stat.DEFENCE)).is_equal(0.0)
		assert_float(player.sheet.value(DAMAGE)).is_equal(1.0)
		assert_float(player.sheet.value(StatModifier.Stat.SKILL_POWER)).is_equal(1.0)
		assert_object(player.character).is_same(data)
		assert_str(player.weapon).is_equal(data.weapons[0].id)


func test_level_and_weapon_count_from_the_start() -> void:
	_lasting.character(&"paladin").gain_xp(1_000_000)
	_lasting.weapons.gain_essence(24)
	for i: int in 4:
		_lasting.weapons.upgrade(&"sword_and_shield")
	var player: RunPlayer = RunPlayer.new(_lasting, &"paladin", &"sword_and_shield")
	assert_int(player.health.maximum()).is_equal(131)
	assert_int(player.health.current).is_equal(131)
	assert_float(player.sheet.value(DAMAGE)).is_equal_approx(1.08, 0.0001)
	# The bonus belongs to this weapon and this character.
	assert_int(RunPlayer.new(_lasting, &"mage", &"staff").health.maximum()).is_equal(70)
	assert_float(RunPlayer.new(_lasting, &"mage", &"staff").sheet.value(DAMAGE)).is_equal(1.0)


func test_a_level_gained_in_the_run_counts_from_the_next_one() -> void:
	var reward: Reward = Reward.new()
	reward.xp = 12350
	_player.gain(reward)
	assert_int(_lasting.character(&"paladin").level()).is_equal(20)
	assert_int(_player.health.maximum()).is_equal(120)


func test_a_gain_goes_to_the_right_places() -> void:
	var reward: Reward = Reward.new()
	reward.xp = 11
	reward.embers = 22
	reward.essence = 3
	_player.gain(reward)
	assert_int(_lasting.character(&"paladin").total_xp).is_equal(11)
	assert_int(_lasting.character(&"mage").total_xp).is_equal(0)
	assert_int(_lasting.weapons.essence).is_equal(3)
	assert_int(_player.embers.amount).is_equal(22)


func test_everything_works_on_the_same_values() -> void:
	_player.health.hit(60.0)
	_player.pouch.add(_healing, 3)
	_player.pouch.add(_ashroot, 1)
	assert_bool(_player.cooking.eat(_healing)).is_true()
	assert_bool(_player.cooking.eat(_ashroot)).is_true()
	assert_int(_player.health.current).is_equal(78)
	assert_int(_player.health.maximum()).is_equal(138)
	assert_float(_player.sheet.value(DAMAGE)).is_equal_approx(1.1, 0.0001)
	assert_bool(_player.cooking.brew(_healing)).is_true()
	assert_bool(_player.drinking.start()).is_true()
	_player.drinking.advance(2.5)
	# 40% of 138, rounded down.
	assert_int(_player.health.current).is_equal(78 + 55)
	_player.embers.gain(50)
	_player.embers.buy(_player.embers.upgrades()[0])
	assert_int(_player.health.maximum()).is_equal(147)
	var chest: GameItem = _item(ItemBase.Kind.CHESTPLATE, [StatModifier.percent(MAX_HEALTH, 0.1)])
	_player.inventory.pick_up(chest)
	_player.inventory.equip(chest)
	assert_int(_player.health.maximum()).is_equal(159)


func test_a_rest_ends_the_food_and_does_not_heal() -> void:
	_player.health.hit(60.0)
	_player.pouch.add(_healing, 1)
	_player.cooking.eat(_healing)
	_player.embers.gain(60)
	_player.embers.buy(_player.embers.upgrades()[2])
	_player.belt.add(_ashroot)
	_player.potions.start(_ashroot)
	_player.rest()
	assert_array(_player.foods.active()).is_empty()
	assert_int(_player.health.current).is_equal(78)
	assert_int(_player.health.maximum()).is_equal(120)
	# What was bought or brewed stays, and the potion runs on.
	assert_float(_player.sheet.value(DAMAGE)).is_equal_approx(1.3, 0.0001)
	assert_int(_player.embers.amount).is_equal(10)
	assert_int(_player.belt.size()).is_equal(1)


func test_food_ends_at_the_normal_maximum() -> void:
	_player.pouch.add(_healing, 1)
	_player.cooking.eat(_healing)
	_player.health.hit(5.0)
	assert_int(_player.health.current).is_equal(133)
	_player.rest()
	assert_int(_player.health.current).is_equal(120)
	assert_int(_player.health.maximum()).is_equal(120)


func test_a_rest_ends_the_penalty_without_costing_health() -> void:
	_player.pouch.add(_healing, 1)
	_player.cooking.eat(_healing)
	_player.health.hit(1000.0)
	assert_bool(_player.is_standing()).is_false()
	_player.revival.advance(3.0, true, 1.0)
	assert_bool(_player.is_standing()).is_true()
	# 120 × (1 + 0.15 − 0.2)
	assert_int(_player.health.maximum()).is_equal(114)
	_player.health.heal(1000)
	_player.rest()
	assert_int(_player.health.maximum()).is_equal(120)
	assert_int(_player.health.current).is_equal(114)
	assert_int(_player.revival.count).is_equal(0)


func test_the_end_takes_everything_of_the_run() -> void:
	var helmet: GameItem = _item(ItemBase.Kind.HELMET)
	_player.inventory.pick_up(helmet)
	_player.inventory.equip(helmet)
	_player.inventory.pick_up(_item(ItemBase.Kind.BOOTS))
	_player.pouch.add(_healing, 2)
	_player.pouch.add(_ashroot, 3)
	_player.cooking.eat(_ashroot)
	_player.belt.add(_healing)
	_player.belt.add(_ashroot)
	_player.potions.start(_ashroot)
	_player.embers.gain(120)
	_player.embers.buy(_player.embers.upgrades()[0])
	_player.drinking.start()
	_player.lose_everything()
	assert_array(_player.inventory.grid_items()).is_empty()
	assert_array(_player.inventory.worn_items()).is_empty()
	assert_int(_player.pouch.count(_healing)).is_equal(0)
	assert_int(_player.pouch.count(_ashroot)).is_equal(0)
	assert_int(_player.belt.size()).is_equal(0)
	assert_object(_player.belt.selected).is_null()
	assert_bool(_player.drinking.is_drinking()).is_false()
	assert_array(_player.foods.active()).is_empty()
	assert_array(_player.potions.active()).is_empty()
	assert_int(_player.embers.amount).is_equal(0)
	assert_int(_player.health.maximum()).is_equal(120)
	assert_float(_player.sheet.value(StatModifier.Stat.DEFENCE)).is_equal(0.0)
	assert_float(_player.sheet.value(DAMAGE)).is_equal(1.0)


func test_listeners_hear_when_everything_is_lost() -> void:
	_player.pouch.add(_ashroot)
	_player.belt.add(_ashroot)
	_player.potions.start(_ashroot)
	_player.embers.gain(5)
	var seen: Array[String] = []
	_player.pouch.changed.connect(func() -> void: seen.append("pouch %d" % _player.pouch.count(_ashroot)))
	_player.belt.changed.connect(func() -> void: seen.append("belt %d" % _player.belt.size()))
	_player.potions.changed.connect(func() -> void: seen.append("potions %d" % _player.potions.active().size()))
	_player.embers.changed.connect(func() -> void: seen.append("embers %d" % _player.embers.amount))
	_player.lose_everything()
	assert_array(seen).contains_exactly_in_any_order(["pouch 0", "belt 0", "potions 0", "embers 0"])
