class_name MenuCamera
extends Camera3D
## Drifts at the campfire, and flies over the valley into the gate of the cathedral on launch.

@export var drift: Vector2 = Vector2(0.12, 0.05)
@export var drift_seconds: float = 17.0

## 0 at the campfire, 1 in the dark hall behind the gate.
var flight: float = 0.0

const PLACES: Array[Vector3] = [Vector3(-0.35, 1.75, 5.7), Vector3(0.9, 5.5, -12.0), Vector3(28, -10.0, -115.0), Vector3(28, -25.5, -186.0)]
const TARGETS: Array[Vector3] = [Vector3(-0.1, 2.05, -4.0), Vector3(6, 4.0, -45.0), Vector3(28, -10.0, -150.0), Vector3(28, -33.0, -225.0)]

var _clock: float = 0.0


func _ready() -> void:
	_update()


func _process(delta: float) -> void:
	_clock += delta
	_update()


func _update() -> void:
	var at: Vector3 = place_at(flight)
	var turn: float = TAU * _clock / drift_seconds
	var sway: Vector3 = Vector3(sin(turn) * drift.x, sin(turn * 1.7) * drift.y, 0)
	look_at_from_position(at + sway, _target_at(flight))


## Where the camera is during the flight, without its drift.
func place_at(part: float) -> Vector3:
	return PLACES[0].bezier_interpolate(PLACES[1], PLACES[2], PLACES[3], smoothstep(0.0, 1.0, part))


## The direction it looks in there.
func view_at(part: float) -> Vector3:
	return place_at(part).direction_to(_target_at(part))


func _target_at(part: float) -> Vector3:
	return TARGETS[0].bezier_interpolate(TARGETS[1], TARGETS[2], TARGETS[3], smoothstep(0.0, 1.0, part))
