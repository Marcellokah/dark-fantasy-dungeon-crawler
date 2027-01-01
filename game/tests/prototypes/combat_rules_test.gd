extends GdUnitTestSuite


func test_stamina_action_needs_some_stamina_and_never_goes_negative() -> void:
	var rules: CombatRules = CombatRules.new(100.0, 20.0)
	assert_bool(rules.spend_stamina(30.0)).is_true()
	assert_float(rules.stamina).is_equal(0.0)
	assert_bool(rules.spend_stamina(1.0)).is_false()


func test_invalid_amounts_change_nothing() -> void:
	var rules: CombatRules = CombatRules.new(100.0, 100.0)
	assert_bool(rules.spend_stamina(0.0)).is_false()
	assert_bool(rules.spend_stamina(-5.0)).is_false()
	rules.damage(-10.0)
	rules.heal(-10.0)
	assert_float(rules.health).is_equal(100.0)
	assert_float(rules.stamina).is_equal(100.0)


@warning_ignore("unused_parameter")
func test_regeneration_does_not_depend_on_frame_rate(fps: int, test_parameters: Array = [[30], [60], [144]]) -> void:
	var rules: CombatRules = CombatRules.new(100.0, 100.0)
	rules.spend_stamina(80.0)
	for i: int in fps * 2:
		rules.tick(1.0 / fps)
	# 2 s minus 0.7 s delay, at 38 per second, from 20.
	assert_float(rules.stamina).is_equal_approx(20.0 + 1.3 * 38.0, 0.01)


func test_death_is_final_and_reported_once() -> void:
	var rules: CombatRules = CombatRules.new(50.0, 100.0)
	var deaths: Array[int] = [0]
	rules.depleted.connect(func() -> void: deaths[0] += 1)
	rules.damage(80.0)
	rules.damage(80.0)
	rules.heal(50.0)
	assert_float(rules.health).is_equal(0.0)
	assert_int(deaths[0]).is_equal(1)


func test_arc_covers_front_only() -> void:
	var origin: Transform3D = Transform3D.IDENTITY
	assert_bool(CombatRules.in_arc(origin, Vector3(0, 0, -1.5), 2.0, 90.0)).is_true()
	assert_bool(CombatRules.in_arc(origin, Vector3(0, 0, 1.5), 2.0, 90.0)).is_false()
	assert_bool(CombatRules.in_arc(origin, Vector3(1.5, 0, 0), 2.0, 90.0)).is_false()
	assert_bool(CombatRules.in_arc(origin, Vector3(0, 0, -2.5), 2.0, 90.0)).is_false()
