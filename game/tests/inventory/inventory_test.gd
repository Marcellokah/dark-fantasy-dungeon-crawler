extends GdUnitTestSuite
## Criteria 8, 9, 10 and 25 of docs/specs/002-progression.md, and the other rules of the backpack.

const ITEMS: ItemRules = preload("res://src/items/item_rules.tres")
const COMMON: ItemRules.Rarity = ItemRules.Rarity.COMMON
const HELMET: int = ItemBase.Kind.HELMET
const CHESTPLATE: int = ItemBase.Kind.CHESTPLATE
const LEGGINGS: int = ItemBase.Kind.LEGGINGS
const BOOTS: int = ItemBase.Kind.BOOTS
const RUNE: int = ItemBase.Kind.RUNE
const DEFENCE: StatModifier.Stat = StatModifier.Stat.DEFENCE
const MAX_HEALTH: StatModifier.Stat = StatModifier.Stat.MAX_HEALTH

var _sheet: StatSheet
var _inventory: Inventory
var _changes: int
var _refusals: Array[Inventory.Problem]
var _dropped: Array[GameItem]


func before_test() -> void:
	_sheet = StatSheet.new({MAX_HEALTH: 100.0, StatModifier.Stat.MAX_STAMINA: 90.0,
			StatModifier.Stat.STAMINA_REGEN: 30.0, StatModifier.Stat.DAMAGE: 1.0, StatModifier.Stat.SKILL_POWER: 1.0})
	_use(Inventory.new(_sheet))


# Criterion 8

func test_helmet_on_the_helmet_slot_gives_six_defence() -> void:
	var helmet: GameItem = _carried(HELMET)
	assert_bool(_inventory.equip_at(helmet, HELMET)).is_true()
	assert_object(_inventory.worn(HELMET)).is_same(helmet)
	assert_array(_inventory.grid_items()).is_empty()
	assert_float(_sheet.value(DEFENCE)).is_equal(6.0)


func test_helmet_on_the_boots_slot_stays_on_its_cells() -> void:
	var helmet: GameItem = _carried(HELMET)
	_inventory.move(helmet, Vector2i(5, 1))
	_changes = 0
	assert_bool(_inventory.equip_at(helmet, BOOTS)).is_false()
	assert_vector(_inventory.cell_of(helmet)).is_equal(Vector2i(5, 1))
	assert_object(_inventory.worn(BOOTS)).is_null()
	assert_float(_sheet.value(DEFENCE)).is_equal(0.0)
	assert_int(_changes).is_equal(0)
	assert_array(_refusals).contains_exactly([Inventory.Problem.WRONG_SLOT])


func test_every_kind_fits_only_its_own_slots() -> void:
	for base: ItemBase in ITEMS.armor + ITEMS.runes:
		var item: GameItem = GameItem.new(base, COMMON)
		_inventory.pick_up(item)
		for slot: int in range(-1, _inventory.slot_count() + 1):
			var fits: bool = slot == base.kind or (base.kind == RUNE and slot in [4, 5, 6])
			var expected: Inventory.Problem = Inventory.Problem.NONE if fits else Inventory.Problem.WRONG_SLOT
			assert_int(_inventory.equip_problem(item, slot)).is_equal(expected)


# Criterion 9

func test_swap_in_a_full_grid_loses_nothing() -> void:
	var old: GameItem = _worn_item(HELMET)
	var helmets: Array[GameItem] = _fill_with_helmets()
	var new: GameItem = helmets[7]
	var cell: Vector2i = _inventory.cell_of(new)
	_changes = 0
	assert_bool(_inventory.equip_at(new, HELMET)).is_true()
	assert_object(_inventory.worn(HELMET)).is_same(new)
	assert_vector(_inventory.cell_of(old)).is_equal(cell)
	assert_int(_inventory.grid_items().size()).is_equal(10)
	for helmet: GameItem in helmets:
		assert_bool(_inventory.carries(helmet)).is_true()
	assert_vector(_inventory.cell_of(new)).is_equal(ItemGrid.NOWHERE)
	assert_float(_sheet.value(DEFENCE)).is_equal(6.0)
	assert_int(_changes).is_equal(1)
	_assert_nothing_overlaps()


func test_old_item_takes_the_place_of_the_new_one_even_when_there_is_room_before_it() -> void:
	var old: GameItem = _worn_item(HELMET)
	var new: GameItem = _carried(HELMET)
	_inventory.move(new, Vector2i(6, 2))
	assert_bool(_inventory.equip(new)).is_true()
	assert_vector(_inventory.cell_of(old)).is_equal(Vector2i(6, 2))


func test_swap_without_room_for_the_old_item_changes_nothing() -> void:
	var big: GameItem = _sized(Vector2i(2, 3))
	_inventory.pick_up(big)
	_inventory.equip(big)
	var helmets: Array[GameItem] = _fill_with_helmets()
	assert_bool(_inventory.equip_at(helmets[0], HELMET)).is_false()
	assert_object(_inventory.worn(HELMET)).is_same(big)
	assert_vector(_inventory.cell_of(helmets[0])).is_equal(Vector2i.ZERO)
	assert_array(_refusals).contains_exactly([Inventory.Problem.NO_ROOM])


func test_old_item_goes_elsewhere_when_it_does_not_fit_in_place_of_the_new_one() -> void:
	var big: GameItem = _sized(Vector2i(2, 3))
	_inventory.pick_up(big)
	_inventory.equip(big)
	var helmet: GameItem = _carried(HELMET)
	var boots: GameItem = _carried(BOOTS)
	_inventory.move(helmet, Vector2i(0, 2))
	_inventory.move(boots, Vector2i(2, 0))
	assert_bool(_inventory.equip(helmet)).is_true()
	# The cells of the helmet are free by now, so the first place is the top left corner.
	assert_vector(_inventory.cell_of(big)).is_equal(Vector2i.ZERO)


# Criterion 10

func test_putting_every_item_on_and_off_restores_every_value() -> void:
	_sheet.add(&"food", [StatModifier.percent(StatModifier.Stat.DAMAGE, 0.1), StatModifier.flat(DEFENCE, 15.0)])
	var before: Array[float] = _values()
	var generator: ItemGenerator = ItemGenerator.new(ITEMS)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 13
	for i: int in 200:
		var item: GameItem = generator.any(i % 3, ItemRules.Rarity.UNCOMMON, random)
		_inventory.pick_up(item)
		assert_bool(_inventory.equip(item)).is_true()
		assert_array(_values()).is_not_equal(before)
		assert_bool(_inventory.unequip(item)).is_true()
		assert_array(_values()).is_equal(before)
		_inventory.drop(item)


func test_a_full_set_adds_up_and_comes_off_exactly() -> void:
	var before: Array[float] = _values()
	var items: Array[GameItem] = []
	for kind: int in [HELMET, CHESTPLATE, LEGGINGS, BOOTS, RUNE, RUNE, RUNE]:
		items.append(_worn_item(kind, [StatModifier.percent(MAX_HEALTH, 0.1)]))
	assert_float(_sheet.value(DEFENCE)).is_equal(30.0)
	assert_float(_sheet.value(MAX_HEALTH)).is_equal_approx(170.0, 0.001)
	assert_array(_inventory.worn_items()).contains_exactly(items)
	for item: GameItem in items:
		_inventory.unequip(item)
	assert_array(_values()).is_equal(before)
	assert_array(_inventory.worn_items()).is_empty()


# Criterion 25

func test_item_stays_on_the_floor_when_the_grid_is_full() -> void:
	var helmets: Array[GameItem] = _fill_with_helmets()
	var rune: GameItem = _item(RUNE)
	_changes = 0
	assert_int(_inventory.pick_up_problem(rune)).is_equal(Inventory.Problem.NO_ROOM)
	assert_array(_refusals).is_empty()
	assert_bool(_inventory.pick_up(rune)).is_false()
	assert_bool(_inventory.carries(rune)).is_false()
	assert_array(_inventory.grid_items()).contains_exactly(helmets)
	assert_int(_changes).is_equal(0)
	assert_array(_refusals).contains_exactly([Inventory.Problem.NO_ROOM])


func test_free_cells_in_the_wrong_shape_are_no_room() -> void:
	var helmets: Array[GameItem] = _fill_with_helmets()
	_inventory.drop(helmets[3])
	assert_int(_inventory.pick_up_problem(_item(CHESTPLATE))).is_equal(Inventory.Problem.NO_ROOM)
	assert_bool(_inventory.pick_up(_item(BOOTS))).is_true()


# Grid

func test_grid_is_ten_by_four_and_fills_row_by_row() -> void:
	assert_vector(_inventory.grid_size()).is_equal(Vector2i(10, 4))
	var cells: Array[Vector2i] = []
	for i: int in 41:
		var rune: GameItem = _item(RUNE)
		if _inventory.pick_up(rune):
			cells.append(_inventory.cell_of(rune))
	assert_int(cells.size()).is_equal(40)
	assert_vector(cells[1]).is_equal(Vector2i(1, 0))
	assert_vector(cells[10]).is_equal(Vector2i(0, 1))
	assert_vector(cells[39]).is_equal(Vector2i(9, 3))


func test_items_stay_inside_the_grid() -> void:
	var chestplate: GameItem = _carried(CHESTPLATE)
	assert_bool(_inventory.move(chestplate, Vector2i(8, 1))).is_true()
	for cell: Vector2i in [Vector2i(9, 1), Vector2i(8, 2), Vector2i(-1, 0), Vector2i(0, -1)]:
		assert_bool(_inventory.move(chestplate, cell)).is_false()
		assert_int(_refusals.pop_back()).is_equal(Inventory.Problem.OUTSIDE_GRID)
	assert_vector(_inventory.cell_of(chestplate)).is_equal(Vector2i(8, 1))


func test_item_can_move_over_its_own_cells_but_not_over_another() -> void:
	var helmet: GameItem = _carried(HELMET)
	var rune: GameItem = _carried(RUNE)
	_inventory.move(rune, Vector2i(3, 1))
	assert_bool(_inventory.move(helmet, Vector2i(1, 0))).is_true()
	assert_bool(_inventory.move(helmet, Vector2i(2, 0))).is_false()
	assert_array(_refusals).contains_exactly([Inventory.Problem.CELLS_TAKEN])
	assert_vector(_inventory.cell_of(helmet)).is_equal(Vector2i(1, 0))


func test_item_is_found_on_each_of_its_cells() -> void:
	var boots: GameItem = _carried(BOOTS)
	_inventory.move(boots, Vector2i(4, 1))
	for cell: Vector2i in [Vector2i(4, 1), Vector2i(5, 1), Vector2i(4, 2), Vector2i(5, 2)]:
		assert_object(_inventory.item_at(cell)).is_same(boots)
	for cell: Vector2i in [Vector2i(3, 1), Vector2i(6, 1), Vector2i(4, 0), Vector2i(4, 3)]:
		assert_object(_inventory.item_at(cell)).is_null()


# Worn items

func test_worn_item_can_be_put_on_a_chosen_cell() -> void:
	var helmet: GameItem = _worn_item(HELMET)
	var rune: GameItem = _carried(RUNE)
	assert_bool(_inventory.move(helmet, Vector2i.ZERO)).is_false()
	assert_int(_inventory.slot_of(helmet)).is_equal(HELMET)
	assert_float(_sheet.value(DEFENCE)).is_equal(6.0)
	_changes = 0
	assert_bool(_inventory.move(helmet, Vector2i(7, 2))).is_true()
	assert_vector(_inventory.cell_of(helmet)).is_equal(Vector2i(7, 2))
	assert_int(_inventory.slot_of(helmet)).is_equal(Inventory.NO_SLOT)
	assert_float(_sheet.value(DEFENCE)).is_equal(0.0)
	assert_int(_changes).is_equal(1)
	assert_vector(_inventory.cell_of(rune)).is_equal(Vector2i.ZERO)


func test_worn_item_stays_on_when_the_grid_is_full() -> void:
	var boots: GameItem = _worn_item(BOOTS)
	_fill_with_helmets()
	assert_bool(_inventory.unequip(boots)).is_false()
	assert_object(_inventory.worn(BOOTS)).is_same(boots)
	assert_float(_sheet.value(DEFENCE)).is_equal(4.0)
	assert_array(_refusals).contains_exactly([Inventory.Problem.NO_ROOM])


func test_runes_fill_the_empty_slots_then_replace_the_first() -> void:
	var runes: Array[GameItem] = [_worn_item(RUNE), _worn_item(RUNE), _worn_item(RUNE)]
	assert_int(_inventory.slot_count()).is_equal(7)
	for i: int in 3:
		assert_int(_inventory.slot_of(runes[i])).is_equal(RUNE + i)
		assert_int(_inventory.best_slot(runes[i])).is_equal(RUNE + i)
	var fourth: GameItem = _worn_item(RUNE)
	assert_int(_inventory.slot_of(fourth)).is_equal(RUNE)
	assert_array(_inventory.grid_items()).contains_exactly([runes[0]])


func test_runes_can_move_and_trade_places_between_slots() -> void:
	var health: Health = Health.new(_sheet)
	var strong: GameItem = _worn_item(RUNE, [StatModifier.percent(MAX_HEALTH, 0.1)])
	var plain: GameItem = _worn_item(RUNE)
	health.refill()
	_fill_with_helmets()
	assert_bool(_inventory.equip_at(strong, RUNE + 1)).is_true()
	assert_object(_inventory.worn(RUNE)).is_same(plain)
	assert_object(_inventory.worn(RUNE + 1)).is_same(strong)
	assert_bool(_inventory.equip_at(strong, RUNE + 2)).is_true()
	assert_object(_inventory.worn(RUNE + 1)).is_null()
	assert_array(_inventory.worn_items()).contains_exactly([plain, strong])
	assert_int(health.current).is_equal(110)


func test_swapping_equally_healthy_armor_costs_no_health() -> void:
	var health: Health = Health.new(_sheet)
	_worn_item(HELMET, [StatModifier.percent(MAX_HEALTH, 0.1)])
	assert_int(health.current).is_equal(100)
	health.refill()
	_worn_item(HELMET, [StatModifier.percent(MAX_HEALTH, 0.1)])
	assert_int(health.current).is_equal(110)


func test_equipping_a_worn_item_again_changes_nothing() -> void:
	var helmet: GameItem = _worn_item(HELMET)
	_changes = 0
	assert_bool(_inventory.equip(helmet)).is_true()
	assert_object(_inventory.worn(HELMET)).is_same(helmet)
	assert_array(_inventory.grid_items()).is_empty()
	assert_int(_changes).is_equal(0)


func test_listeners_of_the_stat_sheet_see_the_finished_swap() -> void:
	var old: GameItem = _worn_item(HELMET)
	var new: GameItem = _carried(HELMET)
	var seen: Array[bool] = []
	_sheet.changed.connect(func() -> void:
		seen.append(_inventory.worn(HELMET) == new and _inventory.cell_of(old) != ItemGrid.NOWHERE))
	_inventory.equip(new)
	assert_array(seen).contains_exactly([true])


# Leaving

func test_dropped_items_leave_the_grid_and_the_slots() -> void:
	var helmet: GameItem = _worn_item(HELMET)
	var rune: GameItem = _carried(RUNE)
	assert_bool(_inventory.drop(helmet)).is_true()
	assert_bool(_inventory.drop(rune)).is_true()
	assert_array(_dropped).contains_exactly([helmet, rune])
	assert_bool(_inventory.carries(helmet)).is_false()
	assert_bool(_inventory.carries(rune)).is_false()
	assert_float(_sheet.value(DEFENCE)).is_equal(0.0)
	assert_bool(_inventory.pick_up(helmet)).is_true()


func test_clear_loses_everything_without_dropping_it() -> void:
	_worn_item(HELMET)
	_worn_item(RUNE)
	_carried(BOOTS)
	_changes = 0
	_inventory.clear()
	assert_array(_inventory.grid_items()).is_empty()
	assert_array(_inventory.worn_items()).is_empty()
	assert_float(_sheet.value(DEFENCE)).is_equal(0.0)
	assert_array(_dropped).is_empty()
	assert_int(_changes).is_equal(1)
	assert_int(_inventory.slot_count()).is_equal(7)


func test_items_of_others_and_items_already_carried_are_refused() -> void:
	var stranger: GameItem = _item(HELMET)
	assert_bool(_inventory.move(stranger, Vector2i.ZERO)).is_false()
	assert_bool(_inventory.equip(stranger)).is_false()
	assert_bool(_inventory.equip_at(stranger, HELMET)).is_false()
	assert_bool(_inventory.unequip(stranger)).is_false()
	assert_bool(_inventory.drop(stranger)).is_false()
	assert_bool(_inventory.drop(null)).is_false()
	assert_array(_refusals).has_size(6)
	for problem: Inventory.Problem in _refusals:
		assert_int(problem).is_equal(Inventory.Problem.NOT_CARRIED)
	_refusals.clear()
	var helmet: GameItem = _worn_item(HELMET)
	var rune: GameItem = _carried(RUNE)
	assert_bool(_inventory.pick_up(helmet)).is_false()
	assert_bool(_inventory.pick_up(rune)).is_false()
	assert_array(_refusals).contains_exactly([Inventory.Problem.ALREADY_CARRIED, Inventory.Problem.ALREADY_CARRIED])
	assert_array(_dropped).is_empty()


func test_grid_and_rune_slots_follow_the_rules() -> void:
	var rules: InventoryRules = InventoryRules.new()
	rules.grid_size = Vector2i(2, 1)
	rules.rune_slots = 0
	_use(Inventory.new(_sheet, rules))
	var rune: GameItem = _carried(RUNE)
	assert_bool(_inventory.equip(rune)).is_false()
	assert_array(_refusals).contains_exactly([Inventory.Problem.WRONG_SLOT])
	assert_bool(_inventory.pick_up(_item(RUNE))).is_true()
	assert_bool(_inventory.pick_up(_item(RUNE))).is_false()


func _use(inventory: Inventory) -> void:
	_inventory = inventory
	_changes = 0
	_refusals = []
	_dropped = []
	_inventory.changed.connect(func() -> void: _changes += 1)
	_inventory.refused.connect(func(_refused: GameItem, problem: Inventory.Problem) -> void: _refusals.append(problem))
	_inventory.dropped.connect(func(item: GameItem) -> void: _dropped.append(item))


func _item(kind: int, properties: Array[StatModifier] = []) -> GameItem:
	var base: ItemBase = ITEMS.runes[0] if kind == RUNE else ITEMS.armor[kind]
	assert_int(base.kind).is_equal(kind)
	return GameItem.new(base, COMMON, base.defence, properties)


func _carried(kind: int) -> GameItem:
	var item: GameItem = _item(kind)
	assert_bool(_inventory.pick_up(item)).is_true()
	return item


func _worn_item(kind: int, properties: Array[StatModifier] = []) -> GameItem:
	var item: GameItem = _item(kind, properties)
	assert_bool(_inventory.pick_up(item)).is_true()
	assert_bool(_inventory.equip(item)).is_true()
	return item


## A helmet of an unusual size. Real items of one kind are all equally big.
func _sized(size: Vector2i) -> GameItem:
	var base: ItemBase = ItemBase.new()
	base.kind = ItemBase.Kind.HELMET
	base.size = size
	return GameItem.new(base, COMMON)


## Ten helmets of four cells fill all forty cells.
func _fill_with_helmets() -> Array[GameItem]:
	var helmets: Array[GameItem] = []
	for i: int in 10:
		helmets.append(_carried(HELMET))
	return helmets


func _assert_nothing_overlaps() -> void:
	var seen: Dictionary[GameItem, int] = {}
	for x: int in 10:
		for y: int in 4:
			var item: GameItem = _inventory.item_at(Vector2i(x, y))
			if item != null:
				seen[item] = seen.get(item, 0) + 1
	for item: GameItem in _inventory.grid_items():
		assert_int(seen[item]).is_equal(item.base.size.x * item.base.size.y)


func _values() -> Array[float]:
	var values: Array[float] = []
	for stat: StatModifier.Stat in StatModifier.Stat.values():
		values.append(_sheet.value(stat))
	values.append(_sheet.cooldown(10.0))
	return values
