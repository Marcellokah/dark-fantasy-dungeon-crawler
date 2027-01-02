class_name DistantSounds
extends RefCounted
## Decides when a far sound comes, which one, and from where. Needs no scene.

## Far sounds come from the level of the ear up to this many degrees above it.
const MAX_RISE: float = 20.0

## The last one chosen.
var sound: SoundSet = null
## From the listener to the sound.
var offset: Vector3 = Vector3.ZERO

var _rules: ZoneSounds
var _random: RandomNumberGenerator
var _wait: float = 0.0


func _init(rules: ZoneSounds, random: RandomNumberGenerator = RandomNumberGenerator.new()) -> void:
	_rules = rules
	_random = random
	restart()


## Starts a new full wait.
func restart() -> void:
	_wait = _random.randf_range(_rules.min_wait, _rules.max_wait)


## Returns true in the step in which a new sound comes.
func advance(delta: float) -> bool:
	if _rules.distant.is_empty():
		return false
	_wait -= delta
	if _wait > 0.0:
		return false
	restart()
	sound = _rules.distant.keys()[_random.rand_weighted(PackedFloat32Array(_rules.distant.values()))]
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(_random.randf_range(0.0, MAX_RISE)))
	offset = way.rotated(Vector3.UP, _random.randf_range(0.0, TAU)) * _random.randf_range(_rules.min_distance, _rules.max_distance)
	return true
