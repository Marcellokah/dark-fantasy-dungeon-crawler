class_name EnemyBrain
extends RefCounted
## What an enemy does: notices, approaches, waits, attacks, and how hits interrupt it.
## Needs no scene. The enemy's node calls advance() from the physics step, then moves by the velocity
## and looks along the facing.

const TIME_SLACK: float = ActionRunner.TIME_SLACK

var rules: EnemyRules
var health: Health
var runner: ActionRunner = ActionRunner.new()
var strikes: StrikeTracker = StrikeTracker.new(runner)
## Horizontal, one unit long.
var facing: Vector3 = Vector3.FORWARD
## The average of the last step, so a walk that began within the step is not too long.
var velocity: Vector3 = Vector3.ZERO
## The running attack, or null.
var attack: EnemyAttack = null

var _random: RandomNumberGenerator
var _picker: AttackPicker
var _poise: Poise
var _noticed: bool = false
var _defenceless: bool = false
var _riposted: bool = false
var _strike: int = 0
var _wait: float = 0.0


func _init(enemy_rules: EnemyRules, random: RandomNumberGenerator = RandomNumberGenerator.new()) -> void:
	rules = enemy_rules
	_random = random
	_picker = AttackPicker.new(rules, random)
	_poise = Poise.new(rules)
	health = Health.new(StatSheet.new({StatModifier.Stat.MAX_HEALTH: float(rules.max_health)}))
	runner.finished.connect(_on_strike_finished)


func has_noticed() -> bool:
	return _noticed


func is_dead() -> bool:
	return health.current <= 0


## After a parry: does not move or attack.
func is_defenceless() -> bool:
	return _defenceless


## Once after every parry.
func can_be_riposted() -> bool:
	return _defenceless and not _riposted


## Stays defenceless until end_riposte(), even if its time would run out.
func begin_riposte() -> void:
	_riposted = true


## Recovers at once, even if there is defenceless time left.
func end_riposte() -> void:
	if _riposted:
		_riposted = false
		_defenceless = false
		runner.recover()


## The offset points from the enemy to the player.
func advance(delta: float, to_player: Vector3) -> void:
	# Closes the strike of the previous step here, even if nobody asked whether it landed.
	strikes.end_step()
	velocity = Vector3.ZERO
	if runner.paused or is_dead():
		return
	var offset: Vector3 = Vector3(to_player.x, 0.0, to_player.z)
	if offset.length() <= rules.notice_range:
		_noticed = true
	_poise.advance(delta)
	if _riposted:
		return
	var left: float = delta
	while left > 0.0:
		# A listener may have killed or stopped it within the step.
		if runner.paused or is_dead():
			velocity = Vector3.ZERO
			return
		if runner.is_busy() or runner.is_staggered():
			left = _advance_runner(left, offset)
		elif _noticed:
			left = _advance_free(left, offset, delta)
		else:
			return


## Takes a hit. Returns the health lost.
func receive(damage: float) -> int:
	_noticed = true
	var lost: int = health.hit(damage)
	if is_dead():
		_stop_attack()
		_defenceless = false
		_riposted = false
		runner.interrupt()
		runner.recover()
	elif not is_defenceless() and _poise.hit(lost):
		_stagger(rules.poise_stagger, false)
	return lost


## The player parried the strike.
func make_defenceless() -> void:
	if not is_dead():
		_stagger(rules.defenceless_time, true)


## Stops at every change of phase, because turning depends on it. Returns the time left.
func _advance_runner(delta: float, offset: Vector3) -> float:
	velocity = Vector3.ZERO
	var step: float = delta
	if runner.is_busy():
		step = minf(delta, runner.phase_time_left())
		if runner.phase() == ActionRunner.Phase.WINDUP:
			_turn(offset, rules.windup_turn_speed * step)
	var left: float = delta - step + runner.advance(step)
	if not runner.is_staggered():
		_defenceless = false
	return left


func _advance_free(delta: float, offset: Vector3, whole_step: float) -> float:
	var in_range: bool = offset.length() <= rules.attack_range
	var step: float = minf(delta, _wait) if in_range else delta
	_turn(offset, rules.turn_speed * step)
	_wait = maxf(0.0, _wait - step)
	if _wait < TIME_SLACK:
		_wait = 0.0
	if not in_range:
		if rad_to_deg(facing.angle_to(offset)) <= rules.walk_angle:
			velocity = offset.normalized() * rules.speed * step / whole_step
	elif _wait <= 0.0:
		attack = _picker.pick()
		_strike = 0
		runner.request(attack.strikes[0])
	return delta - step


func _turn(offset: Vector3, degrees: float) -> void:
	if offset.is_zero_approx():
		return
	var angle: float = facing.signed_angle_to(offset, Vector3.UP)
	var limit: float = deg_to_rad(degrees)
	facing = facing.rotated(Vector3.UP, clampf(angle, -limit, limit)).normalized()


func _on_strike_finished(_done: CombatAction) -> void:
	_strike += 1
	if _strike < attack.strikes.size():
		runner.request(attack.strikes[_strike])
	else:
		_stop_attack()


func _stagger(seconds: float, defenceless: bool) -> void:
	_stop_attack()
	_defenceless = defenceless
	runner.stagger(seconds)


## Also starts a new wait. It does not pass during a stagger, so it counts from the end of that.
func _stop_attack() -> void:
	_wait = _random.randf_range(rules.min_wait, rules.max_wait)
	attack = null
