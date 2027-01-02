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
## Stops the action and the stamina, for the short freeze when a hit lands.
var paused: bool = false

var _stamina: Stamina
var _next: CombatAction = null


## Enemies have no stamina and leave it out.
func _init(stamina: Stamina = null, combat_rules: CombatRules = CombatRules.new()) -> void:
	_stamina = stamina
	rules = combat_rules


func is_busy() -> bool:
	return current != null


func phase() -> Phase:
	if current == null:
		return Phase.IDLE
	if elapsed < current.windup - TIME_SLACK:
		return Phase.WINDUP
	if elapsed < current.windup + current.active - TIME_SLACK:
		return Phase.ACTIVE
	return Phase.RECOVERY


## Starts the action if possible, otherwise remembers it when it is only slightly early.
## Returns true only if it started now.
func request(action: CombatAction) -> bool:
	var wait: float = 0.0 if current == null else current.opens_at(action) - elapsed
	if wait <= TIME_SLACK:
		return _start(action)
	if wait <= rules.buffer_time + TIME_SLACK:
		_next = action
	return false


## Ends the action at once, for example when the character is hit. Forgets the remembered button.
func interrupt() -> void:
	current = null
	_next = null


func advance(delta: float) -> void:
	if paused:
		return
	var left: float = delta
	while current != null:
		var change_at: float = current.duration() if _next == null else current.opens_at(_next)
		var wait: float = change_at - elapsed
		if _stamina != null:
			_stamina.hold()
		if wait > left + TIME_SLACK:
			elapsed += left
			return
		elapsed = change_at
		left = maxf(0.0, left - wait)
		var next: CombatAction = _next
		_next = null
		if next != null and _start(next):
			continue
		if current != null and elapsed >= current.duration() - TIME_SLACK:
			_finish()
	if _stamina != null:
		_stamina.advance(left)


func _start(action: CombatAction) -> bool:
	if _stamina != null and not _stamina.can_afford(action.stamina_cost):
		return false
	var cancelled: CombatAction = current
	_next = null
	current = action
	elapsed = 0.0
	if _stamina != null:
		_stamina.spend(action.stamina_cost)
		_stamina.hold()
	# Reported last, so a listener already sees the new action and cannot start a third one.
	if cancelled != null:
		finished.emit(cancelled)
		# A listener may have interrupted the new action.
		if current != action:
			return false
	started.emit(action)
	return true


func _finish() -> void:
	var done: CombatAction = current
	current = null
	finished.emit(done)
