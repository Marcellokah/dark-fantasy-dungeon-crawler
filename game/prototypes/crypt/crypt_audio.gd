class_name CryptAudio
extends Node
## Synthesizes every sound at startup, so the prototype needs no audio files.

const RATE: int = 22050

var _sounds: Dictionary[StringName, AudioStreamWAV] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 5
	_sounds[&"swing"] = _noise_burst(0.28, 0.16, 0.0, 0.5)
	_sounds[&"hit"] = _noise_burst(0.3, 0.35, 75.0, 0.95)
	_sounds[&"hurt"] = _noise_burst(0.4, 0.12, 55.0, 0.95)
	_sounds[&"roll"] = _noise_burst(0.35, 0.07, 0.0, 0.5)
	_sounds[&"death"] = _noise_burst(1.6, 0.05, 41.0, 0.9)
	var drone: AudioStreamPlayer = AudioStreamPlayer.new()
	drone.stream = _drone()
	drone.volume_db = -17.0
	add_child(drone)
	drone.play()


func play(sound: StringName, volume_db: float = -8.0) -> void:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = _sounds[sound]
	player.volume_db = volume_db
	player.pitch_scale = _rng.randf_range(0.9, 1.1)
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _noise_burst(length: float, brightness: float, tone: float, loudness: float) -> AudioStreamWAV:
	var samples: PackedFloat32Array = []
	var low: float = 0.0
	var count: int = int(length * RATE)
	for i: int in count:
		var t: float = float(i) / count
		low = lerpf(low, _rng.randf_range(-1, 1), brightness)
		var envelope: float = pow(1.0 - t, 3.0) if tone > 0.0 else pow(sin(PI * t), 2.0)
		var body: float = sin(TAU * tone * (1.0 - 0.35 * t) * i / RATE) if tone > 0.0 else 0.0
		samples.append((low * 1.4 + body * 0.8) * envelope * loudness)
	return _stream(samples)


func _drone() -> AudioStreamWAV:
	var samples: PackedFloat32Array = []
	# Whole periods in 4 seconds, so the loop has no click.
	for i: int in RATE * 4:
		var t: float = float(i) / RATE
		samples.append((sin(TAU * 41.0 * t) + 0.7 * sin(TAU * 61.5 * t) + 0.35 * sin(TAU * 82.25 * t)) * (0.35 + 0.12 * sin(TAU * 0.25 * t)))
	var stream: AudioStreamWAV = _stream(samples)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = samples.size()
	return stream


func _stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data: PackedByteArray = []
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
