class_name CombatRules
extends RefCounted
## Health, stamina and hit geometry. No scene needed, so it is easy to test.

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal depleted

const STAMINA_DELAY: float = 0.7
const STAMINA_PER_SECOND: float = 38.0

var max_health: float
var max_stamina: float
var health: float
var stamina: float
var _delay_left: float = 0.0


func _init(health_points: float, stamina_points: float) -> void:
	max_health = health_points
	max_stamina = stamina_points
	health = health_points
	stamina = stamina_points


func is_alive() -> bool:
	return health > 0.0


## Souls rule: any stamina left is enough to act, the bar just cannot go below zero.
func spend_stamina(cost: float) -> bool:
	if cost <= 0.0 or stamina <= 0.0:
		return false
	stamina = maxf(stamina - cost, 0.0)
	_delay_left = STAMINA_DELAY
	stamina_changed.emit(stamina, max_stamina)
	return true


func tick(delta: float) -> void:
	var regen_time: float = maxf(delta - _delay_left, 0.0)
	_delay_left = maxf(_delay_left - delta, 0.0)
	if regen_time > 0.0 and stamina < max_stamina:
		stamina = minf(stamina + STAMINA_PER_SECOND * regen_time, max_stamina)
		stamina_changed.emit(stamina, max_stamina)


func damage(amount: float) -> void:
	if amount <= 0.0 or not is_alive():
		return
	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	if not is_alive():
		depleted.emit()


func heal(amount: float) -> void:
	if amount <= 0.0 or not is_alive():
		return
	health = minf(health + amount, max_health)
	health_changed.emit(health, max_health)


## True when target is within reach and inside the arc in front of the attacker (-Z is forward).
static func in_arc(attacker: Transform3D, target: Vector3, reach: float, arc_degrees: float) -> bool:
	var offset: Vector3 = target - attacker.origin
	offset.y = 0.0
	if offset.length() > reach:
		return false
	if offset.length() < 0.01:
		return true
	var forward: Vector3 = -attacker.basis.z
	forward.y = 0.0
	return rad_to_deg(forward.angle_to(offset)) <= arc_degrees * 0.5
