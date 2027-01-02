extends GdUnitTestSuite
## Criteria 11 and 12 of docs/specs/009-audio.md in the real crypt. Time only moves when a test says so,
## except for the far sounds, which fade by themselves.

var _world: int
var _effects: int


func before_test() -> void:
	Sounds.stop_all()
	_world = AudioServer.get_bus_index(&"World")
	_effects = AudioServer.get_bus_effect_count(_world)


func after_test() -> void:
	Sounds.stop_all()


func test_the_crypt_has_air_and_a_crackle_at_every_torch() -> void:
	var hall: ZoneHall = _open("gothic_crypt")
	var air: Array[Node] = hall.ambience.find_children("*", "AudioStreamPlayer", true, false)
	assert_int(air.size()).is_equal(1)
	var torches: Array[Node] = hall.ambience.find_children("*", "AudioStreamPlayer3D", true, false)
	assert_int(torches.size()).is_equal(hall.torch_count())
	var lights: Array[Node] = hall.find_children("*", "OmniLight3D", true, false)
	for torch: AudioStreamPlayer3D in torches:
		assert_float(torch.max_distance).is_equal(6.0)
		assert_bool(lights.any(func(light: Node3D) -> bool: return light.global_position.is_equal_approx(torch.global_position))).is_true()
	for player: Node in air + torches:
		assert_bool(player.get(&"playing")).is_true()
		assert_bool(((player.get(&"stream")) as AudioStreamOggVorbis).loop).is_true()
		assert_str(player.get(&"bus")).is_equal("World")


func test_silence_takes_one_second_and_ends_when_told() -> void:
	var ambience: ZoneAmbience = _open("gothic_crypt").ambience
	var full: Array[float] = _volumes(ambience)
	ambience.silence()
	_wait(ambience, 0.9)
	for i: int in full.size():
		assert_float(_volumes(ambience)[i]).is_between(full[i] * 0.05, full[i] * 0.15)
	_wait(ambience, 0.2)
	for volume: float in _volumes(ambience):
		assert_float(volume).is_less(0.0001)
	# Nothing new comes, however long it lasts.
	_wait(ambience, 60.0)
	assert_array(Sounds.active_voices()).is_empty()
	ambience.resume()
	_wait(ambience, 1.1)
	for i: int in full.size():
		assert_float(_volumes(ambience)[i]).is_equal_approx(full[i], 0.0001)
	_wait(ambience, 20.0)
	assert_array(Sounds.active_voices()).is_not_empty()


## Near a torch only max_db limits it, so that has to fall as well.
func test_silence_reaches_a_torch_right_beside_the_player() -> void:
	var ambience: ZoneAmbience = _open("gothic_crypt").ambience
	ambience.silence()
	_wait(ambience, 1.1)
	for torch: AudioStreamPlayer3D in ambience.find_children("*", "AudioStreamPlayer3D", true, false):
		assert_float(torch.max_db).is_less(-80.0)


func test_silence_also_ends_the_far_sound_that_is_playing() -> void:
	var ambience: ZoneAmbience = _open("gothic_crypt").ambience
	# The bell is the longest, so it would go on by itself.
	_wait_for_sound(ambience, "crypt_bell")
	var voice: SoundVoice = Sounds.active_voices()[-1]
	assert_bool(voice.own).is_false()
	ambience.silence()
	await get_tree().create_timer(0.6).timeout
	assert_bool(voice.is_playing()).is_true()
	await get_tree().create_timer(0.55).timeout
	assert_bool(voice.is_playing()).is_false()


func test_the_far_sound_is_placed_around_the_camera() -> void:
	var hall: ZoneHall = _open("gothic_crypt")
	var camera: Camera3D = hall.get_node("PreviewCamera")
	camera.make_current()
	_wait_for_sound(hall.ambience, "")
	assert_vector(Sounds.active_voices()[-1].place).is_equal_approx(camera.global_position + hall.ambience.distant.offset, Vector3.ONE * 0.001)


func test_the_echo_stays_in_the_crypt() -> void:
	var hall: ZoneHall = _open("gothic_crypt")
	assert_int(AudioServer.get_bus_effect_count(_world)).is_equal(_effects + 1)
	assert_object(AudioServer.get_bus_effect(_world, _effects)).is_instanceof(AudioEffectReverb)
	_wait_for_sound(hall.ambience, "")
	remove_child(hall)
	assert_int(AudioServer.get_bus_effect_count(_world)).is_equal(_effects)
	assert_array(Sounds.active_voices()).is_empty()


func test_a_zone_without_sounds_is_silent() -> void:
	var look: ZoneLook = (load("res://assets/zones/gothic_crypt.tres") as ZoneLook).duplicate()
	look.sounds = null
	var hall: ZoneHall = auto_free(ZoneHall.new())
	hall.look = look
	add_child(hall)
	assert_int(hall.torch_count()).is_greater(0)
	assert_object(hall.ambience).is_null()
	assert_array(hall.find_children("*", "AudioStreamPlayer", true, false)).is_empty()
	assert_array(hall.find_children("*", "AudioStreamPlayer3D", true, false)).is_empty()
	assert_int(AudioServer.get_bus_effect_count(_world)).is_equal(_effects)


func test_a_zone_may_have_only_some_of_the_sounds() -> void:
	var ambience: ZoneAmbience = auto_free(ZoneAmbience.create(ZoneSounds.new(), [Vector3.ZERO]))
	add_child(ambience)
	_wait(ambience, 30.0)
	ambience.silence()
	_wait(ambience, 2.0)
	assert_int(ambience.get_child_count()).is_equal(0)
	assert_int(AudioServer.get_bus_effect_count(_world)).is_equal(_effects)


func _open(id: String) -> ZoneHall:
	var hall: ZoneHall = auto_free((load("res://scenes/zones/%s.tscn" % id) as PackedScene).instantiate())
	add_child(hall)
	hall.ambience.set_process(false)
	return hall


func _wait(ambience: ZoneAmbience, seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		ambience._process(1.0 / 60.0)


## An empty name takes any sound.
func _wait_for_sound(ambience: ZoneAmbience, wanted: String) -> void:
	for i: int in 100000:
		var before: int = Sounds.active_voices().size()
		ambience._process(0.5)
		if Sounds.active_voices().size() > before:
			if wanted.is_empty() or ambience.distant.sound.resource_path.contains(wanted):
				return
			Sounds.stop_all()
	fail("%s never came" % wanted)


func _volumes(ambience: ZoneAmbience) -> Array[float]:
	var found: Array[float] = []
	for player: Node in ambience.get_children():
		found.append(db_to_linear(player.get(&"volume_db")))
	return found
