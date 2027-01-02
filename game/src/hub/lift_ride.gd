class_name LiftRide
extends RefCounted
## The chain lift: who stands on it, the ride down while the level loads, and the way back when it cannot.

## Load the level in the background, then call loaded() or load_failed(). Once per ride.
signal load_started
## The level is loaded and the picture is black: change the scene now.
signal level_due
## The lift is back in the hall after a failed load, and can be started again.
signal failed(text: String)

enum State { WAITING, RIDING, RETURNING, ARRIVED }

const COMPANION_TEXT: String = "Waiting for your companion"

var timing: HubTiming
## Everybody who plays must stand on the lift. Lower it when a player leaves the game.
var players: int
var state: State = State.WAITING
## Used as a set of player numbers.
var _aboard: Dictionary[int, bool] = {}
var _ride: LaunchSequence = LaunchSequence.new()
var _returned: float = 0.0
var _return_time: float = 0.0
var _return_travel: float = 0.0
var _return_darkness: float = 0.0


func _init(player_count: int = 1, hub_timing: HubTiming = HubTiming.new()) -> void:
	players = player_count
	timing = hub_timing


func step_on(player: int) -> void:
	_aboard[player] = true


func step_off(player: int) -> void:
	_aboard.erase(player)


## Show COMPANION_TEXT while this is true.
func waits_for_companion() -> bool:
	return state == State.WAITING and not _aboard.is_empty() and _aboard.size() < players


## The use button of one player. Returns true when it started the ride: do not pass the same press to skip().
func press(player: int) -> bool:
	if state != State.WAITING or not _aboard.has(player) or _aboard.size() < players:
		return false
	state = State.RIDING
	_ride = LaunchSequence.new()
	_ride.held = true
	_ride.start(timing.descent_time, timing.fade_time)
	load_started.emit()
	return true


## Call it for any button of any player during the ride.
func skip() -> void:
	if state == State.RIDING:
		_ride.skip()


func loaded() -> void:
	if state == State.RIDING:
		_ride.held = false


## Also when the loaded level cannot be opened.
func load_failed() -> void:
	if state != State.RIDING and state != State.ARRIVED:
		return
	_return_travel = travel()
	_return_darkness = darkness()
	_return_time = maxf(minf(timing.return_time, _return_travel), _return_darkness * timing.fade_time)
	_returned = 0.0
	state = State.RETURNING


func advance(delta: float) -> void:
	if state == State.RIDING:
		_ride.advance(delta)
		if _ride.state == LaunchSequence.State.DONE:
			state = State.ARRIVED
			level_due.emit()
	elif state == State.RETURNING:
		_returned += delta
		if _returned >= _return_time:
			state = State.WAITING
			failed.emit(LaunchSequence.LOAD_FAILED_TEXT)


## How far down the lift is, in seconds of descent. Goes on past descent_time while the level loads.
func travel() -> float:
	match state:
		State.WAITING:
			return 0.0
		State.RETURNING:
			return 0.0 if _return_time <= 0.0 else _return_travel * (1.0 - _returned / _return_time)
	return _ride.flown()


## 0 in the hall, 1 from the planned end of the descent on.
func progress() -> float:
	if timing.descent_time <= 0.0:
		return 0.0 if state == State.WAITING else 1.0
	return clampf(travel() / timing.descent_time, 0.0, 1.0)


## 0 is clear, 1 is black.
func darkness() -> float:
	match state:
		State.WAITING:
			return 0.0
		State.RETURNING:
			return 0.0 if timing.fade_time <= 0.0 else maxf(0.0, _return_darkness - _returned / timing.fade_time)
	return _ride.darkness()
