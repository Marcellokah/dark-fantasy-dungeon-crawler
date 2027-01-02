extends GdUnitTestSuite
## The menu leads into the first zone, gates lead on, and the last one leads back.

const SAVE: String = "user://test_zone_tour.json"


func before_test() -> void:
	_remove_save()
	ZoneTour.start_zone = 0


func after_test() -> void:
	_remove_save()
	ZoneTour.start_zone = 0


func test_stepping_visits_ten_zones_and_returns() -> void:
	var tour: ZoneTour = _open_tour()
	var first: String = tour.zone_title()
	var seen: Dictionary[String, bool] = {}
	for i: int in 10:
		seen[tour.zone_title()] = true
		_press(tour, KEY_N)
	assert_int(seen.size()).is_equal(10)
	assert_str(tour.zone_title()).is_equal(first)
	_press(tour, KEY_0)
	assert_str(tour.zone_title()).is_equal("Fekete nap")
	_press(tour, KEY_4)
	assert_str(tour.zone_title()).is_equal("Gótikus kripta")
	assert_int(tour.find_children("*", "WorldEnvironment", true, false).size()).is_equal(1)


func test_walking_through_every_gate_ends_in_the_menu() -> void:
	var tour: ZoneTour = _open_tour()
	var menus: Array[int] = []
	tour.open_menu = func() -> void: menus.append(1)
	var visited: Array[String] = []
	for i: int in 10:
		visited.append(tour.zone_title())
		assert_str(SaveGame.new(SAVE).level()).is_equal("res://scenes/zones/%s.tscn" % ZoneTour.ZONES[i])
		await _walk_to_the_end(tour)
	assert_array(visited).has_size(10)
	assert_str(visited[0]).is_equal("Benőtt romok")
	assert_str(visited[9]).is_equal("Fekete nap")
	assert_int(menus.size()).is_equal(1)


func test_menu_starts_in_the_ruins_and_continues_where_the_player_was() -> void:
	var menu: TourMenu = auto_free((load("res://prototypes/tour/tour_menu.tscn") as PackedScene).instantiate())
	assert_int(ZoneTour.zone_index(menu.first_level)).is_equal(0)
	assert_str(menu.save_path).is_equal((load("res://prototypes/tour/zone_tour.gd") as GDScript).get_property_default_value(&"save_path"))
	assert_str(menu.save_path).is_not_equal(SaveGame.DEFAULT_PATH)
	menu.save_path = SAVE
	menu.settings_path = "user://test_zone_tour.cfg"
	var opened: Array[String] = []
	menu.open_level = func(level: String) -> bool:
		opened.append(level)
		return true
	add_child(menu)
	menu._on_new_game()
	menu.launch.advance(menu.new_game_flight + menu.fade_time + 0.1)
	assert_array(opened).contains_exactly(["res://scenes/zones/overgrown_ruins.tscn"])
	assert_int(ZoneTour.zone_index("res://scenes/main.tscn")).is_equal(-1)
	ZoneTour.start_zone = 5
	assert_str(_open_tour().zone_title()).is_equal("Fagyott börtön")


func _open_tour() -> ZoneTour:
	var tour: ZoneTour = auto_free((load("res://prototypes/tour/zone_tour.tscn") as PackedScene).instantiate())
	tour.save_path = SAVE
	tour.fade_time = 0.02
	add_child(tour)
	return tour


func _walk_to_the_end(tour: ZoneTour) -> void:
	var body: CharacterBody3D = tour.find_children("*", "CharacterBody3D", false, false)[0]
	await get_tree().physics_frame
	# One long step along the middle of the hall, stopped only by what stands there.
	body.move_and_collide(Vector3(0, 0.05, ZoneHall.FAR + 0.9 - body.position.z))
	for i: int in 20:
		await get_tree().physics_frame


func _remove_save() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func _press(tour: ZoneTour, key: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	tour._unhandled_input(event)
