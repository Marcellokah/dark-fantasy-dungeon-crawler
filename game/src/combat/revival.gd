class_name Revival
extends RefCounted
## What happens to one player at 0 health: on the ground, then revived by the other player or dead.
## Call advance() from the physics step, after the hits of that step were handed out.

signal fell
signal revived
signal died

enum State { STANDING, DOWN, DEAD }

const TIME_SLACK: float = ActionRunner.TIME_SLACK
## In metres. Rounding must not decide at exactly the limit.
const REACH_SLACK: float = 0.001
## The penalty is this one source on the stat sheet, each revival replaces it.
const PENALTY_SOURCE: StringName = &"revival_penalty"

var rules: RevivalRules
var state: State = State.STANDING
## Seconds left on the ground. Stands still while the other player is helping.
var time_left: float = 0.0
## Seconds the other player has been helping without a break.
var progress: float = 0.0
## Revivals since the last rest room.
var count: int = 0

var _sheet: StatSheet
var _health: Health


func _init(sheet: StatSheet, health: Health, revival_rules: RevivalRules = RevivalRules.new()) -> void:
	_sheet = sheet
	_health = health
	rules = revival_rules
	_health.changed.connect(_follow_health)


## Holding is whether the other player holds the button and is able to help, so neither staggered nor
## on the ground. Help in the step where the time would run out still counts.
func advance(delta: float, holding: bool = false, distance: float = INF) -> void:
	if state != State.DOWN:
		return
	if holding and distance <= rules.reach + REACH_SLACK:
		progress += delta
		if progress >= rules.revive_time - TIME_SLACK:
			_revive()
		return
	progress = 0.0
	time_left = maxf(0.0, time_left - delta)
	if time_left <= TIME_SLACK:
		time_left = 0.0
		state = State.DEAD
		died.emit()


## The helper was hit: the revival starts over, even if the button stays pressed.
func interrupt() -> void:
	progress = 0.0


## The maximum health is back to normal in the rest room. The current health does not grow.
func rest() -> void:
	count = 0
	_sheet.remove(PENALTY_SOURCE)


func _revive() -> void:
	count += 1
	var penalty: float = minf(count * rules.health_penalty, rules.max_health_penalty)
	_sheet.add(PENALTY_SOURCE, [StatModifier.percent(StatModifier.Stat.MAX_HEALTH, -penalty)])
	# Standing first, so that whoever listens to the health already sees it.
	_stand()
	_health.revive(rules.revived_health)
	revived.emit()


func _stand() -> void:
	state = State.STANDING
	progress = 0.0
	time_left = 0.0


func _follow_health() -> void:
	if _health.current > 0:
		# Also after a refill for a new attempt.
		if state != State.STANDING:
			_stand()
	elif state == State.STANDING:
		state = State.DOWN
		time_left = rules.down_time
		fell.emit()
