class_name PulseLight
extends OmniLight3D
## Light with a double heartbeat. It never goes fully dark.

@export var peak: float = 2.5
@export var beats_per_second: float = 0.8
@export_range(0.0, 1.0) var rest: float = 0.45
## Material with the pulse shader that should beat together with this light.
@export var veins: ShaderMaterial

var _clock: float = 0.0


## Strength from 0 to 1 at a point of the beat, 0 to 1.
static func beat(phase: float) -> float:
	return clampf(exp(-phase * 7.0) + 0.6 * exp(-absf(phase - 0.28) * 14.0), 0.0, 1.0)


func _process(delta: float) -> void:
	_clock += delta
	var strength: float = beat(fposmod(_clock * beats_per_second, 1.0))
	light_energy = peak * lerpf(rest, 1.0, strength)
	if veins != null:
		veins.set_shader_parameter(&"strength", strength)
