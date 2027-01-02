class_name MenuAudio
extends Node
## Crackling fire, quiet wind and menu sounds, synthesized at startup, so no sound files are needed.

const RATE: int = 22050
const WIND_RATE: int = 8000

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _move: AudioStreamPlayer
var _choose: AudioStreamPlayer
var _launch: AudioStreamPlayer


func _ready() -> void:
	_rng.seed = 5
	_player(_fire(), -9.0).play()
	_player(_wind(), -15.0).play()
	_move = _player(_tone(0.07, 190.0, 0.5), -16.0)
	_choose = _player(_tone(0.35, 98.0, 0.9), -9.0)
	_launch = _player(_tone(2.2, 49.0, 1.0), -5.0)


func play_move() -> void:
	_move.play()


func play_choose() -> void:
	_choose.play()


func play_launch() -> void:
	_launch.play()


func _player(stream: AudioStreamWAV, volume_db: float) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.bus = GameSettings.EFFECTS_BUS
	add_child(player)
	return player


func _fire() -> AudioStreamWAV:
	var samples: PackedFloat32Array = []
	var low: float = 0.0
	var crack: float = 0.0
	for i: int in RATE * 5:
		var noise: float = _rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.035)
		if _rng.randf() < 0.00055:
			crack = _rng.randf_range(0.15, 0.9)
		crack *= 0.985
		samples.append(low * 1.1 + noise * crack * 0.55)
	return _stream(samples, RATE, true)


func _wind() -> AudioStreamWAV:
	var samples: PackedFloat32Array = []
	var low: float = 0.0
	var lower: float = 0.0
	var count: int = WIND_RATE * 9
	for i: int in count:
		var t: float = TAU * i / count
		low = lerpf(low, _rng.randf_range(-1.0, 1.0), 0.09 + 0.05 * sin(t * 2.0))
		lower = lerpf(lower, low, 0.12)
		samples.append(lower * (3.2 + 1.8 * sin(t) + 0.9 * sin(t * 3.0)))
	return _stream(samples, WIND_RATE, true)


func _tone(length: float, pitch: float, loudness: float) -> AudioStreamWAV:
	var samples: PackedFloat32Array = []
	var low: float = 0.0
	var count: int = int(length * RATE)
	for i: int in count:
		var t: float = float(i) / count
		low = lerpf(low, _rng.randf_range(-1.0, 1.0), 0.06)
		var body: float = sin(TAU * pitch * (1.0 - 0.2 * t) * i / RATE) + 0.4 * sin(TAU * pitch * 1.5 * i / RATE)
		samples.append((body * 0.55 + low * 0.7) * pow(1.0 - t, 3.0) * minf(i / 60.0, 1.0) * loudness)
	return _stream(samples, RATE, false)


func _stream(samples: PackedFloat32Array, rate: int, looped: bool) -> AudioStreamWAV:
	var count: int = samples.size()
	if looped:
		# The end blends into the start, so the loop has no click.
		var blend: int = mini(rate / 2, count / 4)
		count -= blend
		for i: int in blend:
			samples[i] = lerpf(samples[count + i], samples[i], float(i) / blend)
	var data: PackedByteArray = []
	data.resize(count * 2)
	for i: int in count:
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	return stream
