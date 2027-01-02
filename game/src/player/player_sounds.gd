class_name PlayerSounds
extends Node
## The sounds the paladin makes alone: steps, rolls, swings, grunts and panting.
## What a sword hits is heard in the fight itself, see HitSounds.

@export_group("Movement")
@export var step_run: SoundSet
@export var step_sprint: SoundSet
@export var roll: SoundSet
@export_group("Sword")
@export var swing_light: SoundSet
@export var swing_heavy: SoundSet
@export_group("Voice")
@export var grunt: SoundSet
@export var last_breath: SoundSet
@export var panting: SoundSet
## The panting starts at empty stamina and fades from this much.
@export_range(0.0, 1000.0, 1.0) var recovered_stamina: float = 30.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var panting_fade: float = 0.4

var breath: Panting
var _player: Player
var _panting_voice: SoundVoice = null
var _heard_strike: int = 0
## After the last breath, even if the dead are struck again.
var _silent: bool = false


func _ready() -> void:
	# After the player, so a strike is heard in the step in which it begins.
	process_physics_priority = 6


## The player calls this when its own parts are ready.
func listen_to(player: Player) -> void:
	_player = player
	breath = Panting.new(player.stamina, recovered_stamina)
	breath.started.connect(_on_out_of_breath)
	breath.recovered.connect(_end_panting.bind(panting_fade))
	breath.silenced.connect(_end_panting.bind(0.0))
	player.died.connect(breath.die)
	player.runner.started.connect(_on_action_started)
	player.attacks.was_struck.connect(_on_was_struck)
	player.model.stepped.connect(_on_stepped)


func _physics_process(_delta: float) -> void:
	var strike: CombatAction = _player.runner.strike
	if strike == null or _player.runner.strike_number == _heard_strike:
		return
	_heard_strike = _player.runner.strike_number
	if strike.damage > 0.0:
		Sounds.play_own(swing_heavy if strike == _player.moves.heavy else swing_light)


func _exit_tree() -> void:
	_end_panting(0.0)


func _on_stepped() -> void:
	if _player.is_on_floor():
		Sounds.play_own(step_sprint if _player.stamina.is_sprinting() else step_run)


func _on_action_started(action: CombatAction) -> void:
	if action.travels_throughout:
		Sounds.play_own(roll)


func _on_was_struck(_enemy: EnemyBrain, result: Defender.Result) -> void:
	if _silent:
		return
	match HitSounds.voice(result, _player.is_dead()):
		HitSounds.Voice.GRUNT:
			Sounds.play_own(grunt)
		HitSounds.Voice.LAST_BREATH:
			Sounds.play_own(last_breath)
			_silent = true


func _on_out_of_breath() -> void:
	_end_panting(0.0)
	_panting_voice = Sounds.play_own(panting)


func _end_panting(seconds: float) -> void:
	if _panting_voice == null:
		return
	if seconds > 0.0:
		_panting_voice.fade_out(seconds)
	else:
		_panting_voice.stop()
		_panting_voice = null
