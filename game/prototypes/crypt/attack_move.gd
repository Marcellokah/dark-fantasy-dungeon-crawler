class_name AttackMove
extends RefCounted
## Timing and strength of one attack.

enum Style { SLASH_RIGHT, SLASH_LEFT, OVERHEAD }

var style: Style
var windup: float
var active: float
var recovery: float
var damage: float
var stamina_cost: float
var reach: float
var arc: float
var lunge: float


func _init(move_style: Style, timing: Vector3, hit_damage: float, cost: float, hit_reach: float, hit_arc: float, lunge_speed: float) -> void:
	style = move_style
	windup = timing.x
	active = timing.y
	recovery = timing.z
	damage = hit_damage
	stamina_cost = cost
	reach = hit_reach
	arc = hit_arc
	lunge = lunge_speed


func duration() -> float:
	return windup + active + recovery


func is_active(time: float) -> bool:
	return time >= windup and time < windup + active
