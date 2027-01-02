class_name RoomFight
extends RefCounted
## The course of the fight in one room: who is still alive, which doors are open, and the ambush.
## Needs no scene. The room calls advance() from the physics step.

## The hidden enemies come out. Their strikes do not land until may_hit() says so.
signal ambush_started
## The living enemies have to go back to their places, with full health.
signal enemies_returned
## The way on is open, and the item lies in the middle.
signal won

enum State { FIGHTING, ENDING, WON }

var _rules: FightRules
var _enemies: Array[Health]
var _ambush: AmbushSetup
var _state: State = State.FIGHTING
var _ambush_ran: bool = false
var _warning_left: float = 0.0
var _empty_for: float = 0.0
var _returned: bool = false
var _ending_for: float = 0.0


func _init(rules: FightRules, enemies: Array[Health], ambush: AmbushSetup) -> void:
	_rules = rules
	_enemies = enemies
	_ambush = ambush
	_ambush_ran = ambush.hidden.is_empty()


## The doors that lead on, and the item.
func is_won() -> bool:
	return _state == State.WON


## Only the ambush with the closing door shuts it, until the last enemy is dead.
func is_entrance_open() -> bool:
	return _state != State.FIGHTING or _ambush.kind != SpecialPlan.Ambush.CLOSING_DOOR \
		or _ambush.hidden.is_empty() or not _ambush_ran


func is_hidden(enemy: int) -> bool:
	return not _ambush_ran and enemy in _ambush.hidden


## Whether strikes of the enemies can land now.
func may_hit() -> bool:
	return _warning_left <= 0.0


func living() -> int:
	return _enemies.filter(func(health: Health) -> bool: return health.current > 0).size()


## players: how many are alive. One who lies on the ground still counts, a dead one does not.
## inside: how many of these are in the room.
## at_middle: whether one of them has reached the middle of the room.
func advance(delta: float, inside: int, players: int, at_middle: bool) -> void:
	_warning_left = maxf(0.0, _warning_left - delta)
	if _warning_left < ActionRunner.TIME_SLACK:
		_warning_left = 0.0
	match _state:
		State.FIGHTING:
			_wait_for_return(delta, inside)
			if not _ambush_ran and _is_ambush_due(inside, players, at_middle):
				_ambush_ran = true
				_warning_left = _rules.warning_time
				ambush_started.emit()
			if living() == 0:
				_state = State.ENDING
		State.ENDING:
			_ending_for += delta
			if _ending_for + ActionRunner.TIME_SLACK >= _rules.open_delay:
				_state = State.WON
				won.emit()


func _wait_for_return(delta: float, inside: int) -> void:
	if inside > 0:
		_empty_for = 0.0
		_returned = false
		return
	_empty_for += delta
	if _empty_for + ActionRunner.TIME_SLACK < _rules.return_delay:
		return
	# Whoever is hurt from outside later, heals and returns again.
	var hurt: Array[Health] = _enemies.filter(func(health: Health) -> bool:
		return health.current > 0 and health.current < health.maximum())
	if _returned and hurt.is_empty():
		return
	_returned = true
	for health: Health in hurt:
		health.refill()
	enemies_returned.emit()


## If all enemies that can be seen are dead, both kinds start: otherwise the fight would never end.
func _is_ambush_due(inside: int, players: int, at_middle: bool) -> bool:
	if inside == 0 or not _ambush.hidden.any(func(enemy: int) -> bool: return _enemies[enemy].current > 0):
		return false
	var visible: int = _enemies.size() - _ambush.hidden.size()
	var fallen: int = _enemies.size() - living()
	if _ambush.kind == SpecialPlan.Ambush.RISING_DEAD:
		return fallen >= visible * _rules.rise_share
	return inside == players and (at_middle or fallen >= visible)
