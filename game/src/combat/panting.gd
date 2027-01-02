class_name Panting
extends RefCounted
## Whether the character is out of breath: from empty stamina until some of it has come back.

signal started
## Out of breath no more, so the sound may fade.
signal recovered
## Dead, so the sound ends at once.
signal silenced

var active: bool = false
var _stamina: Stamina
var _enough: float
var _dead: bool = false


func _init(stamina: Stamina, enough: float) -> void:
	_stamina = stamina
	_enough = enough
	_stamina.changed.connect(_on_stamina_changed)


func die() -> void:
	_dead = true
	active = false
	silenced.emit()


func _on_stamina_changed() -> void:
	if _dead:
		return
	if _stamina.current <= 0.0:
		if not active:
			active = true
			started.emit()
	# A small maximum must not mean panting forever. Adding up frame times leaves tiny remainders.
	elif active and _stamina.current >= minf(_enough, _stamina.maximum()) - Stamina.EMPTY_SLACK:
		active = false
		recovered.emit()
