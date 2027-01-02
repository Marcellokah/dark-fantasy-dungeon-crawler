extends GdUnitTestSuite
## Criterion 15 of docs/specs/009-audio.md, and how the pool plays near, far and own sounds.

var _pool: SoundPool
var _camera: Camera3D
var _sounds: SoundSet


func after_test() -> void:
	get_tree().paused = false


func before_test() -> void:
	# Away from zero, so a distance measured from the origin would be noticed.
	_camera = auto_free(Camera3D.new())
	add_child(_camera)
	_camera.global_position = Vector3(100, 0, 0)
	_camera.make_current()
	_pool = auto_free(SoundPool.new())
	add_child(_pool)
	_sounds = SoundSet.new()
	for i: int in 4:
		_sounds.variants.append(_long_stream())


func test_of_fifty_sounds_the_nearest_play_and_every_own_one() -> void:
	# Own ones come first, in between and last, far ones before near ones.
	var own: Array[SoundVoice] = []
	for i: int in 50:
		if i % 10 == 0 or i == 49:
			own.append(_pool.play_own(_sounds))
		else:
			_pool.play_at(_sounds, _at(19.0 - i * 0.3))
		assert_int(_pool.active_voices().size()).is_less_equal(32)
	assert_int(_pool.active_voices().size()).is_equal(32)
	assert_int(own.size()).is_equal(6)
	for voice: SoundVoice in own:
		assert_bool(voice.is_playing()).is_true()
	# The other 26 are the nearest of the 44.
	var farthest: float = 0.0
	for voice: SoundVoice in _pool.active_voices():
		if not voice.own:
			farthest = maxf(farthest, _camera.global_position.distance_to(voice.place))
	assert_float(farthest).is_equal_approx(19.0 - 21 * 0.3, 0.001)


func test_when_full_a_farther_sound_is_left_out_and_a_nearer_one_wins() -> void:
	_pool.limit = 2
	var near: SoundVoice = _pool.play_at(_sounds, _at(3))
	var far: SoundVoice = _pool.play_at(_sounds, _at(10))
	assert_object(_pool.play_at(_sounds, _at(11))).is_null()
	assert_bool(near.is_playing() and far.is_playing()).is_true()
	var nearer: SoundVoice = _pool.play_at(_sounds, _at(5))
	assert_bool(nearer.is_playing() and near.is_playing()).is_true()
	assert_bool(far.is_playing()).is_false()


func test_an_own_sound_only_gives_way_to_a_newer_own_one() -> void:
	_pool.limit = 2
	var first: SoundVoice = _pool.play_own(_sounds)
	var second: SoundVoice = _pool.play_own(_sounds)
	assert_object(_pool.play_at(_sounds, _at(1))).is_null()
	var third: SoundVoice = _pool.play_own(_sounds)
	assert_array([first.is_playing(), second.is_playing(), third.is_playing()]).is_equal([false, true, true])


func test_a_sound_beyond_its_distance_is_not_played() -> void:
	assert_object(_pool.play_at(_sounds, _at(20))).is_null()
	assert_object(_pool.play_at(_sounds, _at(19.9))).is_not_null()


func test_a_sound_gets_its_place_its_loudness_and_its_bus() -> void:
	_sounds.volume_db = -6.0
	_sounds.unit_size = 3.0
	var voice: SoundVoice = _pool.play_at(_sounds, _at(4))
	var player: AudioStreamPlayer3D = voice.node()
	assert_vector(player.global_position).is_equal_approx(_at(4), Vector3.ONE * 0.001)
	assert_array([player.volume_db, player.max_db, player.max_distance, player.unit_size]).is_equal([-6.0, -6.0, 20.0, 3.0])
	assert_str(player.bus).is_equal("World")
	assert_float(player.pitch_scale).is_between(0.95, 1.05)
	assert_bool(player.stream in _sounds.variants).is_true()
	voice.place = _at(7)
	assert_vector(player.global_position).is_equal_approx(_at(7), Vector3.ONE * 0.001)
	var own: AudioStreamPlayer = _pool.play_own(_sounds).node()
	assert_float(own.volume_db).is_equal(-6.0)
	assert_str(own.bus).is_equal("World")


func test_variants_and_pitch_change_from_sound_to_sound() -> void:
	var last: AudioStream = null
	var pitches: Dictionary[float, bool] = {}
	for i: int in 12:
		var player: AudioStreamPlayer = _pool.play_own(_sounds).node()
		assert_bool(player.stream == last).is_false()
		last = player.stream
		pitches[player.pitch_scale] = true
	assert_int(pitches.size()).is_greater(6)


## A sound that was left out must not count as the last one heard.
func test_no_variant_repeats_when_sounds_are_left_out() -> void:
	_pool.limit = 3
	var other: SoundSet = SoundSet.new()
	other.variants = [_long_stream()]
	_pool.play_at(other, _at(1))
	_pool.play_at(other, _at(1))
	var last: AudioStream = null
	for i: int in 200:
		var voice: SoundVoice = _pool.play_at(_sounds, _at(4))
		var stream: AudioStream = (voice.node() as AudioStreamPlayer3D).stream
		assert_bool(stream == last).is_false()
		last = stream
		assert_object(_pool.play_at(_sounds, _at(9))).is_null()
		voice.stop()


func test_a_set_without_variants_is_silent() -> void:
	assert_object(_pool.play_own(SoundSet.new())).is_null()
	assert_object(_pool.play_at(SoundSet.new(), _at(1))).is_null()


func test_a_finished_sound_leaves_nothing_behind() -> void:
	_sounds.variants = [_stream(0.05)]
	var voice: SoundVoice = _pool.play_own(_sounds)
	var in_world: SoundVoice = _pool.play_at(_sounds, _at(2))
	for i: int in 200:
		if _pool.get_child_count() == 0:
			break
		await get_tree().process_frame
		OS.delay_msec(5)
	assert_int(_pool.get_child_count()).is_equal(0)
	assert_array(_pool.active_voices()).is_empty()
	assert_bool(voice.is_playing() or in_world.is_playing()).is_false()
	# Harmless on a sound that is over.
	voice.stop()
	voice.fade_out(0.1)
	voice.place = Vector3.ZERO


func test_fading_ends_in_silence() -> void:
	var voice: SoundVoice = _pool.play_own(_sounds)
	voice.fade_out(0.1)
	assert_bool(voice.is_playing()).is_true()
	await get_tree().create_timer(0.3).timeout
	assert_bool(voice.is_playing()).is_false()


## A near sound is limited by max_db, so its volume alone would not be heard falling.
func test_fading_gets_steadily_quieter_near_and_far() -> void:
	_sounds.volume_db = -6.0
	var near: AudioStreamPlayer3D = _fade(_pool.play_at(_sounds, _at(1)))
	var own: AudioStreamPlayer = _fade(_pool.play_own(_sounds))
	var full: float = db_to_linear(-6.0)
	var last: float = full
	# Counted in the time of the frames, so a busy computer does not matter.
	var elapsed: float = 0.0
	for i: int in 3:
		while elapsed < 0.2 * (i + 1):
			await get_tree().process_frame
			elapsed += get_process_delta_time()
		assert_float(near.volume_linear).is_less(last - 0.02)
		# Whether this frame already counts depends on the order of the nodes.
		assert_float(near.volume_linear).is_equal_approx(full * (1.0 - elapsed), full * get_process_delta_time() + 0.02)
		assert_float(db_to_linear(near.max_db)).is_equal_approx(near.volume_linear, 0.001)
		assert_float(own.volume_linear).is_equal_approx(near.volume_linear, 0.05)
		last = near.volume_linear


func test_a_pause_does_not_make_the_pool_forget() -> void:
	# A sound of the scene, such as a menu sound, may also start during the pause.
	for i: int in 32:
		_pool.play_at(_sounds, _at(10))
	get_tree().paused = true
	await get_tree().process_frame
	for i: int in 10:
		_pool.play_own(_sounds)
	assert_int(_pool.active_voices().size()).is_equal(32)
	_pool.stop_all()
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_pool.get_child_count()).is_equal(0)


func test_the_ear_may_be_somewhere_else_than_the_camera() -> void:
	var ear: AudioListener3D = auto_free(AudioListener3D.new())
	add_child(ear)
	ear.global_position = _at(50)
	ear.make_current()
	assert_object(_pool.play_at(_sounds, _at(1))).is_null()
	assert_object(_pool.play_at(_sounds, _at(49))).is_not_null()


func test_an_empty_variant_is_silent() -> void:
	_sounds.variants = [null]
	assert_object(_pool.play_own(_sounds)).is_null()
	assert_int(_pool.get_child_count()).is_equal(0)


func test_a_set_with_an_empty_variant_pushes_nothing_out() -> void:
	_pool.limit = 1
	var playing: SoundVoice = _pool.play_own(_sounds)
	var broken: SoundSet = SoundSet.new()
	broken.variants = [_long_stream(), null]
	for i: int in 4:
		assert_object(_pool.play_own(broken)).is_null()
	assert_bool(playing.is_playing()).is_true()


func test_stop_all_ends_every_sound() -> void:
	var voices: Array[SoundVoice] = [_pool.play_own(_sounds), _pool.play_at(_sounds, _at(2))]
	_pool.stop_all()
	assert_bool(voices[0].is_playing() or voices[1].is_playing()).is_false()
	assert_array(_pool.active_voices()).is_empty()


func test_the_dirt_is_only_on_the_sounds_of_the_world() -> void:
	var world: int = AudioServer.get_bus_index(&"World")
	assert_str(AudioServer.get_bus_send(world)).is_equal("Effects")
	assert_int(AudioServer.get_bus_effect_count(world)).is_equal(2)
	assert_object(AudioServer.get_bus_effect(world, 0)).is_instanceof(AudioEffectDistortion)
	assert_object(AudioServer.get_bus_effect(world, 1)).is_instanceof(AudioEffectLowPassFilter)
	assert_bool(AudioServer.is_bus_effect_enabled(world, 0) and AudioServer.is_bus_effect_enabled(world, 1)).is_true()
	for bus: StringName in [&"Master", &"Music", &"Effects"]:
		assert_int(AudioServer.get_bus_effect_count(AudioServer.get_bus_index(bus))).is_equal(0)


func test_the_game_has_one_pool_with_room_for_32() -> void:
	var sounds: SoundPool = get_tree().root.get_node("Sounds")
	assert_int(sounds.limit).is_equal(32)


func _fade(voice: SoundVoice) -> Node:
	voice.fade_out(1.0)
	return voice.node()


func _at(distance: float) -> Vector3:
	# Towards the origin, so a distance measured from there would give the opposite order.
	return _camera.global_position + Vector3.LEFT * distance


func _long_stream() -> AudioStreamWAV:
	return _stream(30.0)


func _stream(seconds: float) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = 8000
	var data: PackedByteArray = []
	data.resize(roundi(seconds * 8000))
	stream.data = data
	return stream
