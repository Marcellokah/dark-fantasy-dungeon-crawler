class_name ZoneAmbience
extends Node3D
## Plays the ZoneSounds of a zone. The air and the torches never stop, so they have players of their
## own. The far sounds come from the SoundPool like every other effect.

## From full volume to silence, and back.
@export_range(0.01, 10.0, 0.05, "suffix:s") var fade_time: float = 1.0

var distant: DistantSounds
var silent: bool = false
## 0 is silence, 1 is the full volume.
var loudness: float = 1.0
var _sounds: ZoneSounds
var _torches: PackedVector3Array = []
## Each with its full volume.
var _players: Dictionary[Node, float] = {}
var _far: SoundVoice = null
var _bus: int = -1


static func create(sounds: ZoneSounds, torches: PackedVector3Array, random: RandomNumberGenerator = RandomNumberGenerator.new()) -> ZoneAmbience:
	var ambience: ZoneAmbience = ZoneAmbience.new()
	ambience._sounds = sounds
	ambience._torches = torches
	ambience.distant = DistantSounds.new(sounds, random)
	return ambience


func _ready() -> void:
	if _sounds.air != null:
		_play_forever(AudioStreamPlayer.new(), _sounds.air)
	if _sounds.torch != null:
		for at: Vector3 in _torches:
			var fire: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
			fire.position = at
			fire.max_distance = _sounds.torch.max_distance
			fire.unit_size = _sounds.torch.unit_size
			fire.max_db = _sounds.torch.volume_db
			_play_forever(fire, _sounds.torch)


func _enter_tree() -> void:
	_bus = AudioServer.get_bus_index(SoundPool.WORLD_BUS)
	if _sounds.echo != null:
		AudioServer.add_bus_effect(_bus, _sounds.echo)


func _exit_tree() -> void:
	for i: int in range(AudioServer.get_bus_effect_count(_bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(_bus, i) == _sounds.echo:
			AudioServer.remove_bus_effect(_bus, i)
			break
	if _far != null:
		_far.stop()


## Everything falls silent, as a warning or to scare. The sounds of the fight go on.
func silence() -> void:
	if silent:
		return
	silent = true
	if _far != null:
		_far.fade_out(fade_time)


func resume() -> void:
	if silent:
		silent = false
		distant.restart()


func _process(delta: float) -> void:
	var goal: float = 0.0 if silent else 1.0
	if loudness != goal:
		loudness = move_toward(loudness, goal, delta / fade_time)
		for player: Node in _players:
			var volume: float = linear_to_db(maxf(_players[player] * loudness, 0.00001))
			player.set(&"volume_db", volume)
			# A torch nearby is held down by this alone.
			if player is AudioStreamPlayer3D:
				player.set(&"max_db", volume)
	if not silent and distant.advance(delta):
		_far = Sounds.play_at(distant.sound, _ear() + distant.offset)


func _play_forever(player: Node, sounds: SoundSet) -> void:
	player.set(&"bus", SoundPool.WORLD_BUS)
	player.set(&"volume_db", sounds.volume_db)
	player.set(&"stream", sounds.variants[0])
	add_child(player)
	_players[player] = db_to_linear(sounds.volume_db)
	# Each starts somewhere else, otherwise all torches would crackle together.
	player.call(&"play", randf() * sounds.variants[0].get_length())


func _ear() -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return camera.global_position if camera != null else global_position
