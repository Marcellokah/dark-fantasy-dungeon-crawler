extends GdUnitTestSuite
## Criteria 2 and 24 of docs/specs/008-room-generation.md, and the rules of the seed.

const RULES: RunRules = preload("res://src/run/run_rules.tres")
const UPPER: Array[StringName] = [&"overgrown_ruins", &"sunken_canals", &"hungry_kitchens"]
const MIDDLE: Array[StringName] = [&"gothic_crypt", &"burnt_library", &"frozen_prison"]
const LOWER: Array[StringName] = [&"bone_chapel", &"blind_mine", &"root_heart"]
## Orders A to E of the specification. N: normal, E: elite, R: rest, B: boss.
const ORDERS: Array[String] = ["NNRENNRB", "NNRNENRB", "NNRNNERB", "NNNRENRB", "NNNRNERB"]
const LETTERS: Dictionary[RunRules.Room, String] = {
	RunRules.Room.NORMAL: "N",
	RunRules.Room.ELITE: "E",
	RunRules.Room.REST: "R",
	RunRules.Room.BOSS: "B",
}


func test_ten_thousand_areas_use_only_the_five_orders() -> void:
	var counts: Dictionary[String, int] = {}
	for order: String in ORDERS:
		counts[order] = 0
	for i: int in 10000:
		@warning_ignore("integer_division")
		var order: String = _letters(_plan(i / RunRules.AREAS).rooms(i % RunRules.AREAS))
		counts[order] = counts.get(order, 0) + 1
	assert_array(counts.keys()).contains_exactly_in_any_order(ORDERS)
	for order: String in counts:
		assert_int(counts[order]).override_failure_message("%s: %d" % [order, counts[order]]).is_greater_equal(1500)


func test_the_orders_of_the_three_areas_are_independent() -> void:
	var seen: Dictionary[String, bool] = {}
	for run_seed: int in 3000:
		var plan: RunPlan = _plan(run_seed)
		seen["%s %s %s" % [_letters(plan.rooms(0)), _letters(plan.rooms(1)), _letters(plan.rooms(2))]] = true
	assert_int(seen.size()).is_equal(125)


func test_zones_of_a_thousand_runs() -> void:
	var starts: Dictionary[StringName, bool] = {}
	var middle: Dictionary[Array, bool] = {}
	var lower: Dictionary[Array, bool] = {}
	var both: Dictionary[Array, bool] = {}
	var starts_and_orders: Dictionary[String, bool] = {}
	for run_seed: int in 1000:
		var plan: RunPlan = _plan(run_seed)
		starts[plan.first_zone()] = true
		middle[plan.next_zones(0)] = true
		lower[plan.next_zones(1)] = true
		both[plan.next_zones(0) + plan.next_zones(1)] = true
		starts_and_orders["%s %s" % [plan.first_zone(), _letters(plan.rooms(0))]] = true
		assert_array(plan.next_zones(2)).is_empty()
	assert_array(starts.keys()).contains_exactly_in_any_order(UPPER)
	# Exactly the ordered pairs of two different zones, so the Black Sun is never offered.
	assert_array(middle.keys()).contains_exactly_in_any_order(_pairs(MIDDLE))
	assert_array(lower.keys()).contains_exactly_in_any_order(_pairs(LOWER))
	# Each choice has its own luck: every combination happens.
	assert_int(both.size()).is_equal(36)
	assert_int(starts_and_orders.size()).is_equal(15)


func test_every_zone_has_a_look() -> void:
	for zone: StringName in RULES.upper_zones + RULES.middle_zones + RULES.lower_zones:
		assert_bool(ResourceLoader.exists("res://assets/zones/%s.tres" % zone)).override_failure_message(zone).is_true()


func test_the_same_seed_gives_the_same_plan_in_any_order_of_questions() -> void:
	for run_seed: int in [0, 7, -3, 9223372036854775807]:
		var first: RunPlan = _plan(run_seed)
		var second: RunPlan = _plan(run_seed)
		var start: StringName = first.first_zone()
		var doors: Array[StringName] = first.next_zones(0)
		var order: Array[RunRules.Room] = first.rooms(2)
		var roll: int = first.room_random(1, 3, 1, &"enemies").randi()
		assert_int(second.room_random(1, 3, 1, &"enemies").randi()).is_equal(roll)
		second.room_random(0, 1, 0, &"enemies").randi()
		assert_array(second.rooms(2)).is_equal(order)
		assert_array(second.next_zones(0)).is_equal(doors)
		assert_str(second.first_zone()).is_equal(start)
		assert_array(second.rooms(2)).is_equal(order)


func test_every_room_door_and_purpose_has_its_own_luck() -> void:
	var rolls: Dictionary[int, bool] = {}
	var asked: int = 0
	for run_seed: int in [1, 2, 4294967297]:
		for area: int in RunRules.AREAS:
			for room: int in 8:
				for door: int in 2:
					for purpose: StringName in [&"enemies", &"layout"]:
						rolls[_plan(run_seed).room_random(area, room, door, purpose).randi()] = true
						asked += 1
			for purpose: StringName in [&"enemies", &"layout"]:
				rolls[_plan(run_seed).area_random(area, purpose).randi()] = true
				asked += 1
	assert_int(rolls.size()).is_equal(asked)


func _plan(run_seed: int) -> RunPlan:
	return RunPlan.new(RULES, run_seed)


func _letters(rooms: Array[RunRules.Room]) -> String:
	var text: String = ""
	for room: RunRules.Room in rooms:
		text += LETTERS[room]
	return text


func _pairs(zones: Array[StringName]) -> Array[Array]:
	var pairs: Array[Array] = []
	for left: StringName in zones:
		for right: StringName in zones:
			if left != right:
				pairs.append([left, right])
	return pairs
