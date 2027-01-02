extends GdUnitTestSuite
## Criteria 15, 18 and 22 of docs/specs/008-room-generation.md.

const RUN_RULES: RunRules = preload("res://src/run/run_rules.tres")
const DOOR_RULES: DoorRules = preload("res://src/run/door_rules.tres")
const RULES: SpecialRules = preload("res://src/run/special_rules.tres")
const NORMAL: RunRules.Room = RunRules.Room.NORMAL
const ELITE: RunRules.Room = RunRules.Room.ELITE
const NOWHERE: int = SpecialPlan.NOWHERE


func test_ambushes_of_ten_thousand_areas() -> void:
	var with_ambush: int = 0
	var kinds: Dictionary[int, int] = {SpecialPlan.Ambush.CLOSING_DOOR: 0, SpecialPlan.Ambush.RISING_DEAD: 0}
	for i: int in 10000:
		@warning_ignore("integer_division")
		var run: RunPlan = RunPlan.new(RUN_RULES, i / RunRules.AREAS)
		var area: int = i % RunRules.AREAS
		var doors: DoorPlan = DoorPlan.new(DOOR_RULES, run)
		var plan: SpecialPlan = SpecialPlan.new(RULES, run, doors)
		var rooms: Array[RunRules.Room] = run.rooms(area)
		var found: Array[int] = []
		for room: int in rooms.size():
			if plan.ambush(area, room) != SpecialPlan.Ambush.NONE:
				found.append(room)
				kinds[plan.ambush(area, room)] += 1
		assert_int(found.size()).is_less_equal(1)
		if found.is_empty():
			assert_int(plan.ambush_room(area)).is_equal(NOWHERE)
			continue
		with_ambush += 1
		assert_int(plan.ambush_room(area)).is_equal(found[0])
		assert_int(rooms[found[0]]).is_equal(NORMAL)
		assert_int(found[0]).is_greater(0)
		for offer: DoorOffer in doors.offers(area, found[0]):
			assert_bool(offer.hard).is_false()
	assert_float(with_ambush / 10000.0).is_equal_approx(0.6, 0.015)
	assert_float(float(kinds[SpecialPlan.Ambush.RISING_DEAD]) / with_ambush).is_equal_approx(0.5, 0.03)


func test_event_doors_of_a_thousand_runs() -> void:
	var seen: Dictionary[Array, bool] = {}
	for run_seed: int in 1000:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var plan: SpecialPlan = _plan(run)
		var events: Array[StringName] = []
		for area: int in RunRules.AREAS:
			var rooms: Array[RunRules.Room] = run.rooms(area)
			var room: int = plan.event_room(area)
			assert_int(room).is_greater(0)
			assert_int(rooms[room]).is_equal(NORMAL)
			assert_bool(rooms[room + 1] in [NORMAL, ELITE]).is_true()
			assert_array(events).not_contains([plan.event(area)])
			events.append(plan.event(area))
		seen[events] = true
	# Every order of the three events. The Dying Wanderer has no story yet.
	assert_int(seen.size()).is_equal(6)
	for events: Array in seen:
		assert_array(events).contains_exactly_in_any_order([&"blood_altar", &"gauntlet", &"cursed_chest"])


func test_niches_of_a_thousand_runs() -> void:
	var areas: int = 0
	var places: Dictionary[int, bool] = {}
	for run_seed: int in 1000:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var plan: SpecialPlan = _plan(run)
		var embers: int = 0
		for area: int in RunRules.AREAS:
			var room: int = plan.niche_room(area)
			if room == NOWHERE:
				continue
			assert_int(run.rooms(area)[room]).is_equal(NORMAL)
			embers += RULES.niche_embers
			areas += 1
			places[room] = true
		assert_int(embers).is_less_equal(45)
	# Four normal rooms with 20% each: 1 - 0.8^4.
	assert_float(areas / 3000.0).is_equal_approx(0.59, 0.03)
	assert_array(places.keys()).contains_exactly_in_any_order([0, 1, 2, 3, 4, 5])


func test_every_allowed_place_happens() -> void:
	var ambushes: Dictionary[String, bool] = {}
	var events: Dictionary[String, bool] = {}
	for run_seed: int in 3000:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var order: String = _order(run, 1)
		if _plan(run).ambush_room(1) != NOWHERE:
			ambushes["%s %d" % [order, _plan(run).ambush_room(1)]] = true
		events["%s %d" % [order, _plan(run).event_room(1)]] = true
	assert_array(events.keys()).contains_exactly_in_any_order([
		"NNRENNRB 4", "NNRNENRB 3", "NNRNNERB 3", "NNRNNERB 4", "NNNRENRB 1", "NNNRNERB 1", "NNNRNERB 4"])
	assert_array(ambushes.keys()).contains_exactly_in_any_order([
		"NNRENNRB 1", "NNRENNRB 4", "NNRENNRB 5", "NNRNENRB 1", "NNRNENRB 3", "NNRNENRB 5",
		"NNRNNERB 1", "NNRNNERB 3", "NNRNNERB 4", "NNNRENRB 1", "NNNRENRB 2", "NNNRENRB 5",
		"NNNRNERB 1", "NNNRNERB 2", "NNNRNERB 4"])


func test_areas_have_their_own_luck() -> void:
	var ambushes: Dictionary[Vector2i, bool] = {}
	var kinds: Dictionary[Vector2i, bool] = {}
	var niches: Dictionary[Vector2i, bool] = {}
	var events: Dictionary[Vector2i, bool] = {}
	for run_seed: int in 6000:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		if _order(run, 0) != "NNRNNERB" or _order(run, 1) != "NNRNNERB":
			continue
		var plan: SpecialPlan = _plan(run)
		var rooms: Vector2i = Vector2i(plan.ambush_room(0), plan.ambush_room(1))
		ambushes[rooms] = true
		kinds[Vector2i(plan.ambush(0, rooms.x), plan.ambush(1, rooms.y))] = true
		niches[Vector2i(plan.niche_room(0), plan.niche_room(1))] = true
		events[Vector2i(plan.event_room(0), plan.event_room(1))] = true
	assert_int(ambushes.size()).is_equal(16)
	assert_int(kinds.size()).is_equal(9)
	assert_int(niches.size()).is_equal(25)
	assert_int(events.size()).is_equal(4)


func test_plans_do_not_depend_on_earlier_questions() -> void:
	for run_seed: int in 50:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var asked: SpecialPlan = _plan(run)
		for area: int in [2, 0, 1, 2]:
			var fresh: SpecialPlan = _plan(RunPlan.new(RUN_RULES, run_seed))
			assert_str(asked.event(area)).is_equal(fresh.event(area))
			assert_int(asked.ambush_room(area)).is_equal(fresh.ambush_room(area))
			assert_int(asked.niche_room(area)).is_equal(fresh.niche_room(area))


func _plan(run: RunPlan) -> SpecialPlan:
	return SpecialPlan.new(RULES, run, DoorPlan.new(DOOR_RULES, run))


func _order(run: RunPlan, area: int) -> String:
	for order: int in RUN_RULES.area_orders.size():
		if RUN_RULES.rooms(order) == run.rooms(area):
			return RUN_RULES.area_orders[order]
	return ""
