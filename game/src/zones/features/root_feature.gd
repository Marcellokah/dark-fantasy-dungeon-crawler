class_name RootFeature
extends ZoneFeature
## Fleshy roots that crawl over the walls, with veins that beat like a heart.

const PULSE: Shader = preload("res://src/visual/pulse.gdshader")

@export var vein: Color = Color("c2201c")
@export var beats_per_second: float = 0.8
## Paler than the veins, so the flesh keeps its own color.
@export var light_color: Color = Color("ffc4ac")
@export var energy: float = 4.5
@export_range(1, 40) var roots: int = 26


func build(hall: ZoneHall) -> void:
	var flesh: PaintedMeshBuilder = PaintedMeshBuilder.new(hall.painter.blotches(hall.look.trim))
	var cube: BoxMesh = _vein_cube()
	for i: int in roots:
		var side: int = -1 if i % 2 == 0 else 1
		var at: Vector3 = Vector3(side * (ZoneHall.HALF_WIDTH - 0.3), 0.0, lerpf(ZoneHall.NEAR - 1.0, ZoneHall.FAR + 1.0, (i + 0.5) / roots))
		_root(hall, flesh, cube, at, side, i % 3 != 2)
	hall.add_child(flesh.build(0.55))
	for i: int in 6:
		var at: Vector3 = Vector3((-1 if i % 2 == 0 else 1) * 5.6, 2.4, ZoneHall.bay_z(i) + 2.7)
		_pulse(hall, at, cube.material if i == 0 else null, i % 2 == 0)


func has_piece() -> bool:
	return true


func build_piece(niche: ZoneBuilder, _index: int) -> void:
	var flesh: PaintedMeshBuilder = PaintedMeshBuilder.new(niche.painter.blotches(niche.look.trim))
	var cube: BoxMesh = _vein_cube()
	for i: int in 5:
		_root(niche, flesh, cube, Vector3(-(ZoneHall.HALF_WIDTH - 0.3), 0.0, -2.0 + i), -1, i % 3 != 2)
	niche.add_child(flesh.build(0.55))
	_pulse(niche, Vector3(-5.0, 2.4, 0), cube.material, true)


func _vein_cube() -> BoxMesh:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = PULSE
	material.set_shader_parameter(&"color", vein)
	var cube: BoxMesh = BoxMesh.new()
	cube.material = material
	return cube


func _root(hall: ZoneBuilder, flesh: PaintedMeshBuilder, cube: BoxMesh, at: Vector3, side: int, beating: bool) -> void:
	var steps: int = hall.rng.randi_range(16, 30)
	var heading: float = hall.rng.randf_range(-0.8, 0.8)
	for step: int in steps:
		var width: float = lerpf(0.6, 0.15, float(step) / steps)
		flesh.box(Vector3(width, 0.36, width), at, hall.rng.randf_range(0.85, 1.25))
		if step % 2 == 0 and beating:
			var lit: MeshInstance3D = MeshInstance3D.new()
			lit.mesh = cube
			lit.transform = Transform3D(Basis.from_scale(Vector3(0.06, 0.3, 0.07)), at + Vector3(-side * width * 0.5, 0, 0))
			lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hall.add_child(lit)
		heading = clampf(heading + hall.rng.randf_range(-0.5, 0.5), -1.0, 1.0)
		at += Vector3(0, 0.28, heading * 0.3)
		# Above the columns the roots bend in under the vault.
		if at.y > 5.0:
			at.x -= side * 0.28


## veins: the material that beats together with this light, or null.
func _pulse(hall: ZoneBuilder, at: Vector3, veins: ShaderMaterial, shadow: bool) -> void:
	var light: PulseLight = PulseLight.new()
	light.light_color = light_color
	light.peak = energy
	light.beats_per_second = beats_per_second
	if veins != null:
		light.veins = veins
	light.omni_range = 11.0
	light.shadow_enabled = shadow
	light.position = at
	hall.add_child(light)
