class_name ActionRunner
extends RefCounted
## Runs one action at a time and remembers a button pressed slightly early. Call advance() from the
## physics step. Steps are split at every change, so the frame rate does not alter the result.

signal started(action: CombatAction)
## The action ended by itself or was cancelled into the next one. Not emitted by interrupt().
signal finished(action: CombatAction)

enum Phase { IDLE, WINDUP, ACTIVE, RECOVERY }

## Adding up frame times leaves tiny remainders, which must not delay a change by a frame.
const TIME_SLACK: float = 0.0001

var rules: CombatRules
var current: CombatAction = null
## Seconds since the current action started.
var elapsed: float = 0.0
## Seconds until the character can act again. Set by stagger().
var stagger_left: float = 0.0
## Stops the action and the stamina, for the short freeze when a hit lands.
var paused: bool = false
## The last action that ended or was cancelled into the next one. Forgotten when interrupted.
var last: CombatAction = null
## Seconds since the last action ended, while nothing runs.
var idle_time: float = 0.0
## The last action whose active part began. Forgotten when interrupted.
var strike: CombatAction = null
## Grows with every active part, to tell apart two strikes of the same action.
var strike_number: int = 0
## Optional. Takes the requested action when it is about to start and returns the one to start.
var resolver: Callable = Callable()

var _stamina: Stamina
var _next: CombatAction = null
## Changes with every start and interruption, to notice what listeners did.
var _change: int = 0
## Whether the running action has reached its active part.
var _reached_active: bool = false


## Enemies have no stamina and leave it out.
func _init(stamina: Stamina = null, combat_rules: CombatRules = CombatRules.new()) -> void:
	_stamina = stamina
	rules = combat_rules


func is_busy() -> bool:
	return current != null


func is_staggered() -> bool:
	return stagger_left > 0.0


## Whether the last strike is still in its active part.
func is_striking() -> bool:
	return current != null and current == strike and phase() == Phase.ACTIVE


## What the running action does against a strike at this moment.
func active_guard() -> CombatAction.Guard:
	if current == null or (phase() != Phase.ACTIVE and not current.guards_throughout):
		return CombatAction.Guard.NONE
	return current.guard


func phase() -> Phase:
	if current == null:
		return Phase.IDLE
	if elapsed < current.windup - TIME_SLACK:
		return Phase.WINDUP
	if elapsed < current.windup + current.active - TIME_SLACK:
		return Phase.ACTIVE
	return Phase.RECOVERY


## Seconds until the next phase of the running action.
func phase_time_left() -> float:
	if current == null:
		return 0.0
	var end: float = current.duration()
	match phase():
		Phase.WINDUP:
			end = current.windup
		Phase.ACTIVE:
			end = current.windup + current.active
	return maxf(0.0, end - elapsed)


## Seconds until the phase, the action or the stagger changes. Infinite while the character is free.
func time_to_change() -> float:
	if current == null:
		return stagger_left if is_staggered() else INF
	if _next == null:
		return phase_time_left()
	return minf(phase_time_left(), maxf(0.0, current.opens_at(_next) - elapsed))


## Starts the action if possible, otherwise remembers it when it is only slightly early.
## Returns true only if it started now.
func request(action: CombatAction) -> bool:
	var wait: float = stagger_left if current == null else current.opens_at(action) - elapsed
	if wait <= TIME_SLACK:
		return _start(action)
	if wait <= rules.buffer_time + TIME_SLACK:
		_next = action
	return false


## Drops the remembered button. The running action goes on.
func forget_request() -> void:
	_next = null


## Ends the action at once, for example when the character is hit. Forgets the remembered button.
func interrupt() -> void:
	_change += 1
	current = null
	last = null
	strike = null
	_next = null
	if _stamina != null:
		_stamina.release()


## Interrupts the action and lets nothing start for this long. Of two staggers the one that ends
## later counts.
func stagger(seconds: float) -> void:
	interrupt()
	stagger_left = maxf(stagger_left, seconds)
	if _stamina != null:
		_stamina.staggered = is_staggered()


## Ends a stagger early.
func recover() -> void:
	stagger_left = 0.0
	if _stamina != null:
		_stamina.staggered = false


## Returns the part of the step that was left after the last action or stagger ended.
func advance(delta: float) -> float:
	if paused:
		return 0.0
	var left: float = delta
	while current != null or is_staggered():
		if current == null:
			left = _advance_stagger(left)
			if is_staggered():
				return 0.0
			continue
		var change_at: float = current.duration() if _next == null else current.opens_at(_next)
		var wait: float = change_at - elapsed
		if _stamina != null:
			_stamina.hold()
		if wait > left + TIME_SLACK:
			elapsed += left
			_note_strike()
			return 0.0
		elapsed = change_at
		_note_strike()
		left = maxf(0.0, left - wait)
		var next: CombatAction = _next
		_next = null
		if next != null and _start(next):
			continue
		if current != null and elapsed >= current.duration() - TIME_SLACK:
			_finish()
	if _stamina != null:
		_stamina.advance(left)
	idle_time += left
	return left


## Returns the time left after the stagger.
func _advance_stagger(delta: float) -> float:
	var step: float = minf(delta, stagger_left)
	if _stamina != null:
		_stamina.advance(step)
	stagger_left -= step
	if stagger_left > TIME_SLACK:
		return 0.0
	stagger_left = 0.0
	if _stamina != null:
		_stamina.staggered = false
	var next: CombatAction = _next
	_next = null
	if next != null:
		_start(next)
	return delta - step


func _note_strike() -> void:
	if not _reached_active and phase() != Phase.WINDUP:
		_reached_active = true
		strike = current
		strike_number += 1


func _start(requested: CombatAction) -> bool:
	var action: CombatAction = resolver.call(requested) if resolver.is_valid() else requested
	if _stamina != null and not _stamina.can_afford(action.stamina_cost):
		return false
	var cancelled: CombatAction = current
	_next = null
	current = action
	elapsed = 0.0
	_reached_active = false
	if cancelled != null:
		last = cancelled
	_change += 1
	var change: int = _change
	if _stamina != null:
		_stamina.hold()
	# Reported last, so a listener already sees the new action and cannot start a third one.
	if cancelled != null:
		finished.emit(cancelled)
		# A listener may have interrupted the new action, or even started it again.
		if _change != change:
			return false
	if _stamina != null:
		_stamina.spend(action.stamina_cost)
	started.emit(action)
	return true


func _finish() -> void:
	var done: CombatAction = current
	current = null
	last = done
	idle_time = 0.0
	finished.emit(done)
