class_name ZoneGate
extends Node3D
## Doorway at the far end of a hall. The light and mist of the next zone leak through it.

signal entered

const WIDTH: float = 1.9
const HEIGHT: float = 3.1

@export var glow: float = 1.1


## Next is null in the last zone: there the black sun itself is the way out.
func build(hall: ZoneHall, next: ZoneLook) -> void:
	position = Vector3(0, 0, ZoneHall.FAR + 0.45)
	_build_trigger()
	if next == null:
		return
	var frame: PaintedMeshBuilder = PaintedMeshBuilder.new(hall.painter.carved_band())
	for side: int in [-1, 1]:
		frame.box(Vector3(0.5, HEIGHT, 0.75), Vector3(side * (WIDTH * 0.5 + 0.25), HEIGHT * 0.5, 0), 1.0, true)
	frame.box(Vector3(WIDTH + 1.5, 0.625, 1.0), Vector3(0, HEIGHT + 0.3125, 0), 1.0, true)
	frame.box(Vector3(WIDTH + 1.0, 0.125, 1.25), Vector3(0, 0.0625, 0.1), 0.8, true)
	add_child(frame.build())
	# Zones without torches still need a color of their own: crystals, veins, moonlight.
	var tint: Color = next.mist_color.lerp(next.torch_color, 0.35)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint.darkened(0.82)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(WIDTH, HEIGHT)
	quad.material = material
	var opening: MeshInstance3D = MeshInstance3D.new()
	opening.mesh = quad
	opening.position = Vector3(0, HEIGHT * 0.5, -0.1)
	add_child(opening)
	var leak: ParticleCloud = ParticleCloud.puffs(tint.darkened(0.25), 0.3, 1.3, 30, 3.5, Vector3(WIDTH * 0.7, 2.0, 0.1))
	leak.position = Vector3(0, 1.1, 0.1)
	add_child(leak.fly(Vector3.BACK, 0.5, 30.0, Vector3.ZERO, 0.3))
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = tint
	light.light_energy = glow
	light.light_volumetric_fog_energy = 2.0
	light.omni_range = 6.0
	light.position = Vector3(0, 1.8, 1.0)
	add_child(light)


func _build_trigger() -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(WIDTH, 3.0, 1.2)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	var area: Area3D = Area3D.new()
	area.position = Vector3(0, 1.5, 0.4)
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		# Right after a change of zone, physics still sees the player at the previous gate.
		if body is CharacterBody3D and global_position.distance_to(body.global_position) < 3.0:
			entered.emit())
