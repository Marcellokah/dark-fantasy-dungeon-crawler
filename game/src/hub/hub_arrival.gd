class_name HubArrival
extends RefCounted
## The way into the hub: awakening at the campfire, then walking in through the gate.
## One object lives through the whole arrival, so the awakening scene hands it over to the hub scene.
## From the menu there is no awakening: the hub makes a new one and calls enter().

## Load the hub in the background, then call loaded() or load_failed(). Once per awakening.
signal load_started
## The hub is loaded and the awakening is over: change the scene now, then call enter() there.
signal hub_due
## The hub could not be opened. The picture is clear again, and awaken() can be called again.
signal failed(text: String)
signal control_given

enum State { IDLE, AWAKENING, CHANGING, ENTERING, DONE }

var timing: HubTiming
var state: State = State.IDLE
var _phase: LaunchSequence = LaunchSequence.new()


func _init(hub_timing: HubTiming = HubTiming.new()) -> void:
	timing = hub_timing


## After death, victory and the end of a run. Returns false when an arrival is already running.
func awaken() -> bool:
	if state != State.IDLE:
		return false
	state = State.AWAKENING
	_start_phase(timing.awakening_time)
	_phase.held = true
	load_started.emit()
	return true


## The hub scene is there. A skipped awakening skips the entrance too, so control comes at once.
func enter() -> bool:
	if state != State.IDLE and state != State.CHANGING:
		return false
	if _phase.skipped:
		_give_control()
		return true
	var seconds: float = timing.menu_entrance_time if state == State.IDLE else timing.entrance_time
	state = State.ENTERING
	_start_phase(seconds)
	return true


## Call it for any button.
func skip() -> void:
	_phase.skip()


func loaded() -> void:
	if state == State.AWAKENING:
		_phase.held = false


## Also when the loaded hub cannot be opened.
func load_failed() -> void:
	if state != State.AWAKENING and state != State.CHANGING:
		return
	state = State.IDLE
	_phase = LaunchSequence.new()
	failed.emit(LaunchSequence.LOAD_FAILED_TEXT)


func advance(delta: float) -> void:
	if state != State.AWAKENING and state != State.ENTERING:
		return
	_phase.advance(delta)
	if _phase.state != LaunchSequence.State.DONE:
		return
	if state == State.AWAKENING:
		state = State.CHANGING
		hub_due.emit()
	else:
		_give_control()


## From 0 to 1, first in the awakening, then again in the entrance.
func progress() -> float:
	return _phase.flight()


## 0 is clear, 1 is black.
func darkness() -> float:
	return 0.0 if state == State.DONE else _phase.darkness()


func _start_phase(seconds: float) -> void:
	_phase = LaunchSequence.new()
	_phase.fades_only_when_skipped = true
	_phase.start(seconds, timing.fade_time)


func _give_control() -> void:
	state = State.DONE
	control_given.emit()
