class_name PlayerAttacks
extends RefCounted
## The player's attacks, and the exchange of hits with the enemies.
## In each physics step: refresh the targets, advance the defender and the enemies, then settle().

## A strike of the player reached this enemy, which has already taken it.
signal struck(enemy: EnemyBrain, strike: CombatAction)
## A strike of this enemy reached the player. Also emitted for an evaded one.
signal was_struck(enemy: EnemyBrain, result: Defender.Result)

## The offset from the player to every enemy that can be fought.
var targets: Dictionary[EnemyBrain, Vector3] = {}

var _moves: WeaponMoves
var _defender: Defender
var _runner: ActionRunner
var _strikes: StrikeTracker
## The enemy of the running riposte, or null.
var _victim: EnemyBrain = null


func _init(moves: WeaponMoves, defender: Defender, runner: ActionRunner) -> void:
	_moves = moves
	_defender = defender
	_runner = runner
	_strikes = StrikeTracker.new(runner)
	_runner.resolver = _resolve


## Returns true only if it started now. An early press may still start it later.
func light() -> bool:
	return _runner.request(_moves.lights[0])


func heavy() -> bool:
	return _runner.request(_moves.heavy)


## Finds every hit of this step before applying any, so both sides can kill each other.
## Listeners may change the targets while the hits are applied, so those are not read any more then.
func settle() -> void:
	var strike: CombatAction = _strikes.current()
	var hurt: Array[EnemyBrain] = []
	var incoming: Dictionary[EnemyBrain, CombatAction] = {}
	var directions: Dictionary[EnemyBrain, Vector3] = {}
	for enemy: EnemyBrain in targets:
		if enemy.is_dead():
			continue
		if _reaches(strike, enemy):
			hurt.append(enemy)
		var enemy_strike: CombatAction = enemy.strikes.current()
		if enemy.strikes.lands(_defender, enemy.facing, -targets[enemy]):
			incoming[enemy] = enemy_strike
			directions[enemy] = targets[enemy]
	_strikes.end_step()
	for enemy: EnemyBrain in hurt:
		enemy.receive(strike.damage)
		struck.emit(enemy, strike)
	for enemy: EnemyBrain in incoming:
		var result: Defender.Result = _defender.receive(incoming[enemy].damage, directions[enemy])
		if result == Defender.Result.PARRIED:
			enemy.make_defenceless()
		was_struck.emit(enemy, result)
	if _victim != null and _runner.current != _moves.riposte:
		_release_victim()


func _reaches(strike: CombatAction, enemy: EnemyBrain) -> bool:
	if strike == _moves.riposte:
		return enemy == _victim and _strikes.lands(enemy, _defender.facing, targets[enemy], true)
	return _strikes.lands(enemy, _defender.facing, targets[enemy])


## Called at the moment an action starts, so a button pressed early is judged by that moment.
func _resolve(action: CombatAction) -> CombatAction:
	if action != _moves.lights[0] and action != _moves.heavy:
		return action
	var victim: EnemyBrain = _find_victim()
	if victim != null:
		_release_victim()
		_victim = victim
		_victim.begin_riposte()
		return _moves.riposte
	return _moves.heavy if action == _moves.heavy else _next_light()


## The closest enemy that can be riposted.
func _find_victim() -> EnemyBrain:
	var closest: EnemyBrain = null
	for enemy: EnemyBrain in targets:
		var offset: Vector3 = targets[enemy]
		if not enemy.can_be_riposted():
			continue
		if not StrikeTracker.is_within(_defender.facing, offset, _moves.riposte_range, _moves.riposte_angle):
			continue
		if closest == null or offset.length() < targets[closest].length():
			closest = enemy
	return closest


func _next_light() -> CombatAction:
	var previous: CombatAction = _runner.current
	if previous == null and _runner.idle_time <= _moves.combo_window + ActionRunner.TIME_SLACK:
		previous = _runner.last
	# Anything else is not found, which gives the first one.
	return _moves.lights[(_moves.lights.find(previous) + 1) % _moves.lights.size()]


func _release_victim() -> void:
	if _victim != null:
		_victim.end_riposte()
	_victim = null
