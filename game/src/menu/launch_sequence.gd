class_name LaunchSequence
extends RefCounted
## Timing of a launch: camera flight, then fade to black. It can only run once.
## The hub uses it too: HubArrival and LiftRide.

signal finished

enum State { IDLE, FLYING, FADING, DONE }

const LOAD_FAILED_TEXT: String = "The level could not be loaded."

var state: State = State.IDLE
## While something is still loading: the flight goes on past its end, and a black picture stays black.
var held: bool = false
## A flight that runs to its end then finishes with a clear picture.
var fades_only_when_skipped: bool = false
var skipped: bool = false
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
		skipped = true
		state = State.FADING


func advance(delta: float) -> void:
	if state == State.IDLE or state == State.DONE:
		return
	# The camera keeps moving during a skipped flight's fade.
	_flown += delta
	if state == State.FLYING:
		if held or _flown < _flight_time:
			return
		if fades_only_when_skipped:
			_finish()
			return
		state = State.FADING
		# A held flight is long past its end, but its fade starts only now.
		delta = minf(delta, _flown - _flight_time)
	_faded += delta
	if _faded >= _fade_time and not held:
		_finish()


## Seconds since the start. Unlike flight(), it grows on while the flight is held.
func flown() -> float:
	return _flown


## 0 at the campfire, 1 at the end of the flight.
func flight() -> float:
	if state == State.IDLE:
		return 0.0
	return 1.0 if _flight_time <= 0.0 else clampf(_flown / _flight_time, 0.0, 1.0)


## 0 is clear, 1 is black.
func darkness() -> float:
	if state == State.DONE:
		return 0.0 if fades_only_when_skipped and not skipped else 1.0
	return 0.0 if _fade_time <= 0.0 else clampf(_faded / _fade_time, 0.0, 1.0)


func _finish() -> void:
	state = State.DONE
	finished.emit()
