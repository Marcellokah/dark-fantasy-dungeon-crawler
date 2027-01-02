extends GdUnitTestSuite
## Spec 011: the shaft rumbles every 20 to 40 seconds.


func test_rumbles_come_twenty_to_forty_seconds_apart() -> void:
	var rumble: ShaftRumble = auto_free(ShaftRumble.new())
	add_child(rumble)
	rumble.set_process(false)
	var times: Array[float] = []
	var clock: Array[float] = [0.0]
	rumble.rumbled.connect(func() -> void: times.append(clock[0]))
	for i: int in 20000:
		clock[0] += 0.1
		rumble.advance(0.1)
	assert_int(times.size()).is_between(50, 100)
	var last: float = 0.0
	var gaps: Dictionary[int, bool] = {}
	for time: float in times:
		assert_float(time - last).is_between(19.8, 40.2)
		gaps[roundi(time - last)] = true
		last = time
	assert_int(gaps.size()).is_greater(8)


func test_it_plays_as_an_effect() -> void:
	var rumble: ShaftRumble = auto_free(ShaftRumble.new())
	add_child(rumble)
	assert_str(String(rumble.bus)).is_equal(String(GameSettings.EFFECTS_BUS))
	assert_float(rumble.stream.get_length()).is_greater(1.0)


func test_every_rumble_can_be_heard() -> void:
	var rumble: ShaftRumble = auto_free(ShaftRumble.new())
	add_child(rumble)
	rumble.set_process(false)
	assert_bool(rumble.playing).is_false()
	rumble.advance(rumble.longest_wait + 0.1)
	assert_bool(rumble.playing).is_true()
	var data: PackedByteArray = (rumble.stream as AudioStreamWAV).data
	var loudest: int = 0
	for i: int in data.size() / 2:
		loudest = maxi(loudest, absi(data.decode_s16(i * 2)))
	assert_int(loudest).is_greater(3000)
