class_name MenuCamera
extends Camera3D
## Drifts at the campfire, and flies over the valley to the cathedral on launch.

@export var drift: Vector2 = Vector2(0.12, 0.05)
@export var drift_seconds: float = 17.0

## 0 at the campfire, 1 in front of the cathedral.
var flight: float = 0.0

const PLACES: Array[Vector3] = [Vector3(-0.35, 1.75, 5.7), Vector3(0.9, 5.5, -12.0), Vector3(18, 4.0, -70.0), Vector3(27, -4.0, -122.0)]
const TARGETS: Array[Vector3] = [Vector3(-0.1, 2.05, -4.0), Vector3(6, 4.0, -45.0), Vector3(26, -4.0, -130.0), Vector3(28, 2.0, -175.0)]

var _clock: float = 0.0


func _ready() -> void:
	_update()


func _process(delta: float) -> void:
	_clock += delta
	_update()


func _update() -> void:
	var t: float = smoothstep(0.0, 1.0, flight)
	var at: Vector3 = PLACES[0].bezier_interpolate(PLACES[1], PLACES[2], PLACES[3], t)
	var target: Vector3 = TARGETS[0].bezier_interpolate(TARGETS[1], TARGETS[2], TARGETS[3], t)
	var turn: float = TAU * _clock / drift_seconds
	var sway: Vector3 = Vector3(sin(turn) * drift.x, sin(turn * 1.7) * drift.y, 0)
	look_at_from_position(at + sway, target)
