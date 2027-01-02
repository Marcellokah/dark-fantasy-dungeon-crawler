class_name SoundPool
extends Node
## Plays every effect of the world, a limited number at once. When there are too many, the farthest one is left out.
## The own sounds of the local player are never left out for another sound.

const WORLD_BUS: StringName = &"World"

@export_range(1, 128) var limit: int = 32

var picker: SoundPicker = SoundPicker.new()
var _voices: Array[SoundVoice] = []


## A sound of the local player: it is equally loud wherever the camera is. Null when nothing could be played.
func play_own(sounds: SoundSet) -> SoundVoice:
	return _start(sounds, Vector3.ZERO, true)


## A sound at a place in the world. Null when it is too far to hear, or when nearer sounds use up the limit.
func play_at(sounds: SoundSet, place: Vector3) -> SoundVoice:
	return _start(sounds, place, false)


func active_voices() -> Array[SoundVoice]:
	_voices = _voices.filter(func(voice: SoundVoice) -> bool: return voice.is_playing())
	return _voices.duplicate()


## When a scene is left, nothing may go on sounding from it.
func stop_all() -> void:
	for voice: SoundVoice in active_voices():
		voice.stop()
	_voices.clear()


func _start(sounds: SoundSet, place: Vector3, own: bool) -> SoundVoice:
	# An empty place in the list would give a player that never ends.
	if sounds.variants.is_empty() or sounds.variants.has(null):
		push_warning("A sound has no variants or an empty one: %s" % sounds.resource_path)
		return null
	var ear: Vector3 = _ear()
	if not own and ear.distance_to(place) >= sounds.max_distance:
		return null
	if not _make_room(ear, place, own):
		return null
	var voice: SoundVoice = SoundVoice.new(self, sounds, place, own)
	# Only now, because a sound that is left out must not count as the last one heard.
	voice.start(sounds.variants[picker.next_variant(sounds)], picker.next_pitch(sounds))
	_voices.append(voice)
	return voice


## False when the new sound is the one to leave out.
func _make_room(ear: Vector3, place: Vector3, own: bool) -> bool:
	var voices: Array[SoundVoice] = active_voices()
	if voices.size() < limit:
		return true
	var farthest: SoundVoice = null
	for voice: SoundVoice in voices:
		if not voice.own and (farthest == null or ear.distance_to(voice.place) > ear.distance_to(farthest.place)):
			farthest = voice
	if farthest == null:
		# Only own sounds are left, so the oldest of them makes room for a new one.
		if own:
			voices[0].stop()
		return own
	if not own and ear.distance_to(place) >= ear.distance_to(farthest.place):
		return false
	farthest.stop()
	return true


func _ear() -> Vector3:
	var viewport: Viewport = get_viewport()
	var listener: AudioListener3D = viewport.get_audio_listener_3d()
	if listener != null:
		return listener.global_position
	var camera: Camera3D = viewport.get_camera_3d()
	return camera.global_position if camera != null else Vector3.ZERO
