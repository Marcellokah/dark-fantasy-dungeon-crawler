extends GdUnitTestSuite
## Criterion 4 of docs/specs/009-audio.md.


@warning_ignore("unused_parameter")
func test_a_common_sound_never_repeats_itself(variants: int, test_parameters: Array = [[4], [2], [7]]) -> void:
	var picker: SoundPicker = _picker()
	var sounds: SoundSet = _set_of(variants)
	var counts: Array[int] = []
	counts.resize(variants)
	var last: int = -1
	var out_of_order: bool = false
	for i: int in 1000:
		var index: int = picker.next_variant(sounds)
		assert_bool(index == last).is_false()
		out_of_order = out_of_order or (last >= 0 and index != (last + 1) % variants)
		last = index
		counts[index] += 1
	for count: int in counts:
		assert_int(count).is_between(roundi(700.0 / variants), roundi(1300.0 / variants))
	assert_bool(out_of_order).is_equal(variants > 2)


func test_the_pitch_stays_within_five_percent_and_uses_the_whole_range() -> void:
	var picker: SoundPicker = _picker()
	var sounds: SoundSet = _set_of(4)
	var lowest: float = INF
	var highest: float = -INF
	for i: int in 1000:
		var pitch: float = picker.next_pitch(sounds)
		lowest = minf(lowest, pitch)
		highest = maxf(highest, pitch)
	assert_float(lowest).is_between(0.95, 0.955)
	assert_float(highest).is_between(1.045, 1.05)


func test_two_sets_do_not_disturb_each_other() -> void:
	var picker: SoundPicker = _picker()
	var steps: SoundSet = _set_of(2)
	var hits: SoundSet = _set_of(2)
	var last_step: int = picker.next_variant(steps)
	for i: int in 20:
		picker.next_variant(hits)
		if i % 3 == 0:
			picker.next_variant(hits)
		var step: int = picker.next_variant(steps)
		assert_int(step).is_equal(1 - last_step)
		last_step = step


func test_one_variant_may_repeat_and_none_gives_nothing() -> void:
	var picker: SoundPicker = _picker()
	var single: SoundSet = _set_of(1)
	assert_array([picker.next_variant(single), picker.next_variant(single)]).is_equal([0, 0])
	assert_int(picker.next_variant(_set_of(0))).is_equal(-1)


func _picker() -> SoundPicker:
	var picker: SoundPicker = SoundPicker.new()
	picker.random.seed = 11
	return picker


func _set_of(count: int) -> SoundSet:
	var sounds: SoundSet = SoundSet.new()
	for i: int in count:
		sounds.variants.append(AudioStreamWAV.new())
	return sounds
