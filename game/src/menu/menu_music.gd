class_name MenuMusic
extends Node
## The music at the campfire: it fades in, rests after its end, and dies away during the launch.
## MainMenu advances it, together with the launch.

## LOADING until the first picture of the menu is being drawn, READY until it is seen.
enum State { LOADING, READY, SILENT, PLAYING, RESTING, LEAVING }

@export var track: AudioStream
@export_range(-60.0, 6.0, 0.5) var volume_db: float = -6.0
@export_range(0.0, 10.0, 0.1) var fade_in_time: float = 2.0
## Seconds between the end of the track and its next start.
@export_range(0.0, 120.0, 1.0) var rest_time: float = 20.0

var state: State = State.LOADING
## 0 is silence, 1 is the full volume.
var loudness: float = 0.0
var _rested: float = 0.0
## Loudness lost per second while leaving.
var _leave_speed: float = 0.0
var _player: AudioStreamPlayer = AudioStreamPlayer.new()


func _ready() -> void:
	_player.stream = track
	_player.bus = GameSettings.MUSIC_BUS
	_player.finished.connect(_on_track_finished)
	add_child(_player)


func start() -> void:
	state = State.PLAYING
	_set_loudness(1.0 if fade_in_time <= 0.0 else 0.0)
	_player.play()


## Falls silent within this time and does not start again. A second call can only make it faster.
func leave(seconds: float) -> void:
	if state == State.PLAYING:
		_leave_speed = 0.0
	elif state != State.LEAVING:
		_fall_silent()
		return
	state = State.LEAVING
	_leave_speed = maxf(_leave_speed, INF if seconds <= 0.0 else loudness / seconds)


func advance(delta: float) -> void:
	match state:
		State.LOADING:
			# The first step comes before the first picture, and drawing that one can take long.
			state = State.READY
		State.READY:
			# So the time of this step does not count either.
			start()
		State.PLAYING:
			if loudness < 1.0:
				_set_loudness(minf(loudness + delta / fade_in_time, 1.0))
		State.RESTING:
			_rested += delta
			if _rested >= rest_time:
				start()
		State.LEAVING:
			_set_loudness(maxf(loudness - _leave_speed * delta, 0.0))
			# Without the margin, rounding could leave a last step of sound.
			if loudness < 0.0001:
				_fall_silent()


func is_sounding() -> bool:
	return _player.playing and loudness > 0.0


func _on_track_finished() -> void:
	if state == State.PLAYING:
		state = State.RESTING
		_rested = 0.0
	elif state == State.LEAVING:
		_fall_silent()


func _fall_silent() -> void:
	state = State.SILENT
	_set_loudness(0.0)
	_player.stop()


func _set_loudness(value: float) -> void:
	loudness = value
	_player.volume_linear = value * db_to_linear(volume_db)
