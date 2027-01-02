class_name ShaftRumble
extends AudioStreamPlayer3D
## Something moves deep in the shaft from time to time. The sound is synthesized until the hub gets its final sounds.

signal rumbled

const RATE: int = 8000
const SECONDS: float = 5.0

@export_range(1.0, 120.0, 0.5, "suffix:s") var shortest_wait: float = 20.0
@export_range(1.0, 120.0, 0.5, "suffix:s") var longest_wait: float = 40.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _left: float = 0.0


func _ready() -> void:
	_rng.randomize()
	bus = GameSettings.EFFECTS_BUS
	stream = _rumble()
	_left = next_wait()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left += next_wait()
	play()
	rumbled.emit()


## Seconds from one rumble to the next.
func next_wait() -> float:
	return _rng.randf_range(shortest_wait, longest_wait)


func _rumble() -> AudioStreamWAV:
	var noise: RandomNumberGenerator = RandomNumberGenerator.new()
	noise.seed = 11
	var count: int = int(RATE * SECONDS)
	var data: PackedByteArray = []
	data.resize(count * 2)
	var low: float = 0.0
	var lower: float = 0.0
	for i: int in count:
		var t: float = float(i) / count
		low = lerpf(low, noise.randf_range(-1.0, 1.0), 0.05)
		lower = lerpf(lower, low, 0.05)
		var groan: float = sin(TAU * 41.0 * i / RATE) * (0.5 + 0.5 * sin(TAU * 1.3 * i / RATE))
		data.encode_s16(i * 2, int(clampf((lower * 6.0 + groan * 0.25) * sin(PI * t), -1.0, 1.0) * 32000.0))
	var sound: AudioStreamWAV = AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = data
	return sound
