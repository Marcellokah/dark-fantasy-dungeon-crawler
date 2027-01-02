class_name LaunchSequence
extends RefCounted
## Timing of a launch: camera flight, then fade to black. It can only run once.

signal finished

enum State { IDLE, FLYING, FADING, DONE }

var state: State = State.IDLE
var _flight_time: float = 0.0
var _fade_time: float = 0.0
var _flown: float = 0.0
var _faded: float = 0.0


## Returns false when a launch is already running.
func start(flight_time: float, fade_time: float) -> bool:
	if state != State.IDLE:
		return false
	_flight_time = maxf(flight_time, 0.0)
	_fade_time = maxf(fade_time, 0.0)
	state = State.FLYING
	return true


func skip() -> void:
	if state == State.FLYING:
		state = State.FADING


func advance(delta: float) -> void:
	if state == State.IDLE or state == State.DONE:
		return
	# The camera keeps moving during a skipped flight's fade.
	_flown += delta
	if state == State.FLYING:
		if _flown < _flight_time:
			return
		state = State.FADING
		delta = _flown - _flight_time
	_faded += delta
	if _faded >= _fade_time:
		state = State.DONE
		finished.emit()


## 0 at the campfire, 1 at the end of the flight.
func flight() -> float:
	if state == State.IDLE:
		return 0.0
	return 1.0 if _flight_time <= 0.0 else clampf(_flown / _flight_time, 0.0, 1.0)


## 0 is clear, 1 is black.
func darkness() -> float:
	if state == State.DONE:
		return 1.0
	return 0.0 if _fade_time <= 0.0 else clampf(_faded / _fade_time, 0.0, 1.0)
