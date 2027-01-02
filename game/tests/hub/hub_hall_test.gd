extends GdUnitTestSuite
## The hall of the cathedral. Criterion 15 and the floor plan of docs/specs/011-hub.md.

const SCENE: PackedScene = preload("res://scenes/hub/hub.tscn")
const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back", &"sprint", &"roll"]
const SPEED_UP: int = 8

var _hub: Hub


func before_test() -> void:
	_hub = auto_free(SCENE.instantiate())


func after_test() -> void:
	for action: StringName in MOVES:
		Input.action_release(action)
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	await get_tree().process_frame
	await get_tree().process_frame


func test_the_hero_starts_at_the_gate_and_looks_at_the_shaft() -> void:
	await _open()
	assert_vector(_hub.player.global_position).is_equal_approx(Vector3.ZERO, Vector3.ONE * 0.05)
	assert_float(-_hub.player.global_basis.z.z).is_less(-0.99)
	assert_bool(_hub.player.is_on_floor()).is_true()


func test_the_hero_starts_wherever_the_marker_stands() -> void:
	(_hub.get_node("Hall/Spawn1") as Marker3D).position = Vector3(1.0, 0, -2.0)
	await _open()
	assert_vector(_hub.player.global_position).is_equal_approx(Vector3(1.0, 0, -2.0), Vector3.ONE * 0.05)


func test_the_camera_follows_the_hero_from_behind() -> void:
	await _open()
	assert_object(_hub.camera.player).is_same(_hub.player)
	assert_bool(_hub.camera.current).is_true()
	# Behind is towards the gate, and the hero is in the middle of the picture.
	assert_float(_hub.camera.global_position.z).is_greater(1.0)
	assert_float(_hub.camera.global_position.x).is_equal_approx(0.0, 0.05)
	assert_float(-_hub.camera.global_basis.z.z).is_less(-0.9)


func test_the_way_to_the_lift_is_straight_free_and_twenty_metres() -> void:
	await _open()
	for x: float in [-1.0, 0.0, 1.0]:
		_hub.player.global_position = Vector3(x, 0.02, 0)
		var hit: KinematicCollision3D = _hub.player.move_and_collide(Vector3(0, 0, -30.0))
		assert_object(hit).is_not_null()
		# The closed rim of the shaft is the first thing in the way: 0.5 m of rim and 0.3 m of body.
		assert_float(_hub.player.global_position.z).is_equal_approx(-19.2, 0.15)
	assert_float(HubHall.PIT.end.y).is_equal(-20.0)


func test_everything_is_near_the_way_and_visible_from_the_gate() -> void:
	await _open()
	var spots: Dictionary[String, Vector3] = {}
	for marker: Node in _hub.get_node("Hall/Heroes").get_children() + _hub.get_node("Hall/Places").get_children():
		spots[marker.name] = (marker as Marker3D).global_position + Vector3.UP * 1.6
	assert_array(spots.keys()).contains_exactly_in_any_order(["Assassin", "Paladin", "Mage", "Ranger", "Forge", "Altar", "TrainingDummy", "ChainLift"])
	for index: int in HubHall.hook_count():
		spots["hook %d" % index] = HubHall.hook_position(index)
	assert_int(spots.size()).is_equal(18)
	var space: PhysicsDirectSpaceState3D = _hub.get_world_3d().direct_space_state
	for key: String in spots:
		var at: Vector3 = spots[key]
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), Vector2.ZERO, Vector2(0, -20))
		assert_float(nearest.distance_to(Vector2(at.x, at.z))).override_failure_message("%s is too far" % key).is_less_equal(8.0)
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, 1.7, 0), at, 1))
		# A station may be hit itself, but nothing may stand before it.
		var clear: bool = hit.is_empty() or (hit["position"] as Vector3).distance_to(at) < 0.5
		assert_bool(clear).override_failure_message("%s is hidden by something at %s" % [key, hit.get("position")]).is_true()


func test_every_hook_has_its_own_place_on_the_wall() -> void:
	for index: int in HubHall.hook_count():
		var at: Vector3 = HubHall.hook_position(index)
		assert_float(at.x * (-1.0 if index % 2 == 0 else 1.0)).is_between(HubHall.SIDE - 0.5, HubHall.SIDE)
		for other: int in index:
			# The ledge with the candles below a hook is 1.125 m long.
			assert_float(at.distance_to(HubHall.hook_position(other))).override_failure_message("hooks %d and %d overlap" % [index, other]).is_greater(1.125)


func test_the_kneeling_places_look_at_the_way() -> void:
	await _open()
	for place: Marker3D in _hub.get_node("Hall/Heroes").get_children():
		assert_float(-place.global_basis.z.x * signf(place.global_position.x)).is_less(-0.99)


func test_candles_grow_with_the_trophies() -> void:
	await _open()
	assert_int(_hub.hall.burning_candles()).is_equal(12)
	_hub.hall.light_trophy(3)
	assert_int(_hub.hall.burning_candles()).is_equal(17)
	_hub.hall.light_trophy(3)
	_hub.hall.light_trophy(-1)
	_hub.hall.light_trophy(10)
	assert_int(_hub.hall.burning_candles()).is_equal(17)
	for index: int in 10:
		_hub.hall.light_trophy(index)
	assert_int(_hub.hall.burning_candles()).is_equal(62)


func test_trophies_of_the_scene_burn_from_the_start() -> void:
	(_hub.get_node("Hall") as HubHall).trophies = [0, 9]
	await _open()
	assert_int(_hub.hall.burning_candles()).is_equal(22)


func test_every_flame_leans_towards_the_shaft() -> void:
	(_hub.get_node("Hall") as HubHall).trophies = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
	await _open()
	var middle: Vector2 = HubHall.PIT.get_center()
	for flame: MeshInstance3D in _hub.hall.flames():
		var up: Vector3 = flame.global_basis.y.normalized()
		var wanted: Vector2 = (middle - Vector2(flame.global_position.x, flame.global_position.z)).normalized()
		assert_float(rad_to_deg(up.angle_to(Vector3.UP))).is_equal_approx(_hub.hall.flame_lean, 0.1)
		assert_float(Vector2(up.x, up.z).normalized().dot(wanted)).is_greater(0.99)


## Mist below the floor would fill the shaft like water.
func test_the_mist_stays_above_the_floor() -> void:
	await _open()
	var mists: Array[Node] = _hub.find_children("*", "FogVolume", true, false)
	assert_int(mists.size()).is_equal(1)
	var mist: FogVolume = mists[0]
	assert_float(mist.global_position.y - mist.size.y * 0.5).is_greater_equal(0.0)


func test_a_look_without_furniture_colors_is_refused() -> void:
	var look: HubLook = (load("res://assets/hub/cathedral.tres") as HubLook).duplicate()
	assert_array(look.problems()).is_empty()
	look.straw = []
	look.iron = PackedColorArray([Color.WHITE, Color.WHITE])
	assert_array(look.problems()).contains_exactly(["straw needs 3 colors, has 0", "iron needs 3 colors, has 2"])


## Criterion 15, without the luck of a walk: every half metre of the rim and the walls holds the hero.
func test_the_rim_and_the_walls_have_no_gap() -> void:
	await _open()
	var gaps: Array[String] = []
	var rim: Rect2 = HubHall.PIT.grow(HubHall.RIM)
	for i: int in 21:
		var along: float = i * 0.5
		for push: Array in [
			[Vector2(rim.position.x - 0.5, HubHall.PIT.position.y + along), Vector2.RIGHT], [Vector2(rim.end.x + 0.5, HubHall.PIT.position.y + along), Vector2.LEFT],
			[Vector2(HubHall.PIT.position.x + along, rim.position.y - 0.5), Vector2.DOWN], [Vector2(HubHall.PIT.position.x + along, rim.end.y + 0.5), Vector2.UP],
		]:
			if HubHall.PIT.has_point(_push(push[0], push[1])):
				gaps.append("rim at %s" % push[0])
	for i: int in 71:
		for side: float in [-1.0, 1.0]:
			var from: Vector2 = Vector2(side * 6.0, HubHall.GATE - 0.5 - i * 0.5)
			if absf(_push(from, Vector2(side, 0)).x) >= HubHall.SIDE:
				gaps.append("side wall at %s" % from)
	for i: int in 29:
		for end: float in [HubHall.GATE, HubHall.END]:
			var inward: float = signf(HubHall.END - HubHall.GATE) * (1.0 if end == HubHall.GATE else -1.0)
			var from: Vector2 = Vector2(-7.0 + i * 0.5, end + inward)
			var to: Vector2 = _push(from, Vector2(0, -inward))
			if to.y >= HubHall.GATE or to.y <= HubHall.END:
				gaps.append("end wall at %s" % from)
	assert_array(gaps).is_empty()


func test_nobody_walks_through_the_furniture() -> void:
	await _open()
	# From x and z, pushed to the left or right, the hero has to stop before this x.
	var ways: Array[Array] = [
		[Vector2(-4.0, -4.6), -1.0, 5.0, "anvil"], [Vector2(-5.2, -3.6), -1.0, 6.0, "hearth"], [Vector2(-5.5, -2.8), -1.0, 6.69, "crate"],
		[Vector2(5.0, -4.6), 1.0, 6.125, "altar"], [Vector2(-2.5, -9.4), -1.0, 4.05, "dummy"],
	]
	for side: float in [-1.0, 1.0]:
		for z: float in HubHall.PILLARS:
			ways.append([Vector2(side * 2.5, z), side, 3.675, "pillar"])
	for stand: Vector3 in HubHall.STANDS:
		ways.append([Vector2(signf(stand.x) * 1.5, stand.z), signf(stand.x), absf(stand.x) - 0.15, "candle stand"])
	for way: Array in ways:
		var stopped: float = absf(_push(way[0], Vector2(way[1], 0)).x)
		assert_float(stopped).override_failure_message("%s at %s does not stop the hero" % [way[3], way[0]]).is_less(way[2])


## Where the hero ends up after being shoved three metres.
func _push(from: Vector2, direction: Vector2) -> Vector2:
	_hub.player.global_position = Vector3(from.x, 0.02, from.y)
	_hub.player.move_and_collide(Vector3(direction.x, 0, direction.y) * 3.0)
	return Vector2(_hub.player.global_position.x, _hub.player.global_position.z)


## Criterion 15: one minute of pushing against every wall and the rim, running, sprinting and rolling.
func test_nobody_falls_or_gets_out_in_a_minute() -> void:
	await _open()
	# The same 1/60 s steps, only eight times as often.
	Engine.physics_ticks_per_second = 60 * SPEED_UP
	Engine.time_scale = SPEED_UP
	Engine.max_physics_steps_per_frame = 64
	await get_tree().process_frame
	await get_tree().process_frame
	_hub.camera.input_enabled = false
	# x, z and how near is near enough. Points inside a wall keep the hero pushing, the others lead around corners.
	var route: Array[Vector3] = [
		Vector3(0, -19.6, 0.5), Vector3(1.2, -19.6, 0.5), Vector3(-5, -19.6, 0.5), Vector3(-6.2, -19, 0.5), Vector3(-5.4, -25, 0.5), Vector3(-5.4, -30, 0.5),
		Vector3(-5.8, -31.2, 0.5), Vector3(0, -30.4, 0.5), Vector3(5, -30.4, 0.5), Vector3(6.2, -31, 0.5), Vector3(5.4, -25, 0.5), Vector3(5.4, -20.5, 0.5),
		Vector3(6.2, -19, 0.5), Vector3(8, -25, 1.3), Vector3(8, -35, 1.6), Vector3(0, -35, 1.4), Vector3(-8, -35, 1.6), Vector3(-8, -25, 1.3),
		Vector3(-6.3, -19.4, 0.5), Vector3(-6.3, -16.4, 0.5), Vector3(-8, -15, 1.3), Vector3(-6.3, -13.4, 0.5), Vector3(-6.3, -10.8, 0.5),
		Vector3(-8, -9, 1.3), Vector3(-5.5, -7.2, 0.4), Vector3(-5.45, -5.7, 0.25), Vector3(-4.4, -5.2, 0.3), Vector3(-4.4, -3.6, 0.5), Vector3(-5.7, -2.2, 0.5), Vector3(-8, 0, 1.3),
		Vector3(-7, 3, 1.5), Vector3(-3.5, 0.8, 0.5), Vector3(0, 3, 1.6), Vector3(3.5, 0.8, 0.5), Vector3(8, 3, 1.7), Vector3(5.6, -2.8, 0.5), Vector3(5.6, -6.8, 0.5), Vector3(8, -9, 1.3),
		Vector3(6.3, -10.8, 0.5), Vector3(6.3, -13.4, 0.5), Vector3(8, -15, 1.3),
	]
	var goal: int = 0
	var patience: int = 0
	var visited: Dictionary[int, bool] = {}
	var problem: String = ""
	var rolls: int = 0
	var sprints: int = 0
	for step: int in 3600:
		var at: Vector3 = _hub.player.global_position
		var way: Vector2 = Vector2(route[goal].x, route[goal].y) - Vector2(at.x, at.z)
		patience += 1
		if way.length() < route[goal].z:
			visited[goal] = true
			goal = (goal + 1) % route.size()
			patience = 0
		elif patience > 240:
			# Caught on a corner: one point back, and try again.
			goal = maxi(goal - 1, 0)
			patience = 0
		_steer(way.normalized())
		# A roll is four metres long, so it only starts where there is a wall to roll into.
		if step % 90 == 45 and _is_solid(Vector2(route[goal].x, route[goal].y)):
			Input.action_press(&"roll")
		elif step % 90 == 47:
			Input.action_release(&"roll")
		if step % 240 == 120:
			Input.action_press(&"sprint")
		elif step % 240 == 0:
			Input.action_release(&"sprint")
		await get_tree().physics_frame
		rolls += 1 if _hub.player.runner.current == _hub.player.roll else 0
		sprints += 1 if _hub.player.stamina.is_sprinting() else 0
		at = _hub.player.global_position
		var inside: bool = absf(at.x) < HubHall.SIDE and at.z < HubHall.GATE and at.z > HubHall.END
		if at.y < -0.05 or at.y > 0.3 or not inside or HubHall.PIT.has_point(Vector2(at.x, at.z)):
			problem = "at %s in step %d, goal %d" % [at, step, goal]
			break
	assert_str(problem).is_empty()
	assert_int(visited.size()).override_failure_message("only reached %s" % [visited.keys()]).is_equal(route.size())
	assert_int(rolls).is_greater(100)
	assert_int(sprints).is_greater(100)
	assert_int(_hub.player.health.current).is_equal(_hub.player.health.maximum())


func _is_solid(at: Vector2) -> bool:
	return absf(at.x) >= HubHall.SIDE or at.y >= HubHall.GATE or at.y <= HubHall.END or HubHall.PIT.grow(HubHall.RIM).has_point(at)


func _steer(way: Vector2) -> void:
	# The camera decides what forward means.
	var local: Vector2 = way.rotated(deg_to_rad(_hub.camera.yaw))
	for pair: Array in [[&"move_right", local.x], [&"move_left", -local.x], [&"move_back", local.y], [&"move_forward", -local.y]]:
		if pair[1] > 0.01:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func _open() -> void:
	add_child(_hub)
	for i: int in 5:
		await get_tree().physics_frame
