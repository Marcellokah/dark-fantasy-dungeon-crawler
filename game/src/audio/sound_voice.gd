class_name SoundVoice
extends RefCounted
## One sound that is being played by the SoundPool.

var own: bool
var place: Vector3:
	set(value):
		place = value
		if is_instance_valid(_in_world):
			_in_world.position = value
var _flat: AudioStreamPlayer = null
var _in_world: AudioStreamPlayer3D = null


func _init(parent: Node, sounds: SoundSet, at: Vector3, is_own: bool) -> void:
	own = is_own
	if own:
		_flat = AudioStreamPlayer.new()
		_flat.bus = SoundPool.WORLD_BUS
		_flat.volume_db = sounds.volume_db
		_flat.finished.connect(_flat.queue_free)
		parent.add_child(_flat)
	else:
		_in_world = AudioStreamPlayer3D.new()
		_in_world.bus = SoundPool.WORLD_BUS
		_in_world.volume_db = sounds.volume_db
		_in_world.max_db = sounds.volume_db
		_in_world.max_distance = sounds.max_distance
		_in_world.unit_size = sounds.unit_size
		_in_world.finished.connect(_in_world.queue_free)
		parent.add_child(_in_world)
	place = at


func start(stream: AudioStream, pitch: float) -> void:
	var player: Node = node()
	player.set(&"stream", stream)
	player.set(&"pitch_scale", pitch)
	player.call(&"play")


## Also true while the game is paused, because the sound goes on afterwards. A player that has ended is freed.
func is_playing() -> bool:
	var player: Node = node()
	return player != null and not player.is_queued_for_deletion()


func stop() -> void:
	var player: Node = node()
	if player != null:
		player.call(&"stop")
		player.queue_free()


## Fades to silence, then stops.
func fade_out(seconds: float) -> void:
	var player: Node = node()
	if player == null or not is_playing():
		return
	var tween: Tween = player.create_tween()
	tween.tween_method(_set_share.bind(float(player.get(&"volume_linear"))), 1.0, 0.0, seconds)
	tween.tween_callback(stop)


## Share of the full volume. A near sound is held down by max_db alone, so that has to fall too.
func _set_share(share: float, full: float) -> void:
	var volume: float = linear_to_db(maxf(share * full, 0.00001))
	node().set(&"volume_db", volume)
	if _in_world != null:
		_in_world.max_db = volume


## The player node, or null when the sound is over.
func node() -> Node:
	if own:
		return _flat if is_instance_valid(_flat) else null
	return _in_world if is_instance_valid(_in_world) else null
