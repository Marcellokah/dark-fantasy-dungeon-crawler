extends GdUnitTestSuite
## The tour must reach all ten zones, by stepping and by number key.


func test_stepping_visits_ten_zones_and_returns() -> void:
	var tour: ZoneTour = auto_free((load("res://prototypes/tour/zone_tour.tscn") as PackedScene).instantiate())
	add_child(tour)
	var first: String = tour.zone_title()
	var seen: Dictionary[String, bool] = {}
	for i: int in 10:
		seen[tour.zone_title()] = true
		_press(tour, KEY_N)
	assert_int(seen.size()).is_equal(10)
	assert_str(tour.zone_title()).is_equal(first)
	_press(tour, KEY_0)
	assert_str(tour.zone_title()).is_equal("Fehér csarnok")
	_press(tour, KEY_4)
	assert_str(tour.zone_title()).is_equal("Gótikus kripta")
	assert_int(tour.find_children("*", "WorldEnvironment", true, false).size()).is_equal(1)


func _press(tour: ZoneTour, key: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	tour._unhandled_input(event)
