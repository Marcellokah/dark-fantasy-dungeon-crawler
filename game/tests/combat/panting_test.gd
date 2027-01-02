extends GdUnitTestSuite
## Criterion 7 of docs/specs/009-audio.md, without sound.

var _stamina: Stamina
var _panting: Panting
var _events: Array[String] = []


func before_test() -> void:
	_set_up(100.0)


func test_it_lasts_from_empty_to_thirty() -> void:
	_stamina.spend(99.0)
	assert_array(_events).is_empty()
	_stamina.spend(5.0)
	assert_array(_events).is_equal(["started"])
	_stamina.spend(-29.9)
	assert_bool(_panting.active).is_true()
	_stamina.spend(-0.1)
	assert_bool(_panting.active).is_false()
	assert_array(_events).is_equal(["started", "recovered"])


func test_it_starts_only_once_until_recovered() -> void:
	for i: int in 3:
		_stamina.spend(200.0)
		_stamina.spend(-10.0)
	assert_array(_events).is_equal(["started"])
	_stamina.spend(-90.0)
	_stamina.spend(200.0)
	assert_array(_events).is_equal(["started", "recovered", "started"])


func test_it_ends_with_a_small_maximum_too() -> void:
	_set_up(20.0)
	_stamina.spend(20.0)
	_stamina.spend(-19.0)
	assert_bool(_panting.active).is_true()
	_stamina.spend(-1.0)
	assert_bool(_panting.active).is_false()


func test_the_dead_do_not_pant() -> void:
	_stamina.spend(100.0)
	_panting.die()
	assert_bool(_panting.active).is_false()
	_stamina.spend(-50.0)
	_stamina.spend(100.0)
	assert_array(_events).is_equal(["started", "silenced"])


func _set_up(maximum: float) -> void:
	_events = []
	_stamina = Stamina.new(StatSheet.new({StatModifier.Stat.MAX_STAMINA: maximum}))
	_panting = Panting.new(_stamina, 30.0)
	_panting.started.connect(func() -> void: _events.append("started"))
	_panting.recovered.connect(func() -> void: _events.append("recovered"))
	_panting.silenced.connect(func() -> void: _events.append("silenced"))
