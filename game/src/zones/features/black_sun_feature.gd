class_name BlackSunFeature
extends ZoneFeature
## A black sun over the far end of the hall. Its corona is the only light.

const SUN: Shader = preload("res://src/visual/black_sun.gdshader")

@export var corona: Color = Color("ffc878")
## Paler than the corona, because dark stone swallows everything but yellow.
@export var light: Color = Color("ffe2ae")
@export var width: float = 12.5
@export var height: float = 4.9
@export var energy: float = 3.0


func build(hall: ZoneHall) -> void:
	_sun(hall, Vector3(0, height, ZoneHall.FAR), Basis.IDENTITY, width, ZoneHall.NEAR - ZoneHall.FAR + 6.0)


func has_piece() -> bool:
	return true


## A smaller sun in every niche: they look at each other through the whole room.
func build_piece(niche: ZoneBuilder, _index: int) -> void:
	_sun(niche, Vector3(-ZoneHall.HALF_WIDTH, height * 0.7, 0), Basis(Vector3.UP, PI * 0.5), 5.0, 26.0)


## Shines along the z axis of the turn. reach is the length of its beam.
func _sun(hall: ZoneBuilder, at: Vector3, turn: Basis, wide: float, reach: float) -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SUN
	material.set_shader_parameter(&"corona", corona)
	material.set_shader_parameter(&"noise", hall.flame_noise())
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * wide
	quad.material = material
	var sun: MeshInstance3D = MeshInstance3D.new()
	sun.name = "BlackSun"
	sun.mesh = quad
	sun.transform = Transform3D(turn, at + turn.z * 0.6)
	sun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall.add_child(sun)
	# One beam down the hall, so every pillar throws its shadow at the players.
	var beam: SpotLight3D = SpotLight3D.new()
	beam.light_color = light
	beam.light_energy = energy
	beam.light_volumetric_fog_energy = 0.35
	beam.spot_range = reach
	beam.spot_attenuation = 0.5
	beam.spot_angle = 62.0
	beam.shadow_enabled = true
	var from: Vector3 = at + turn.z
	beam.transform = Transform3D(Basis.looking_at(Vector3(at.x, at.y - height + 1.5, at.z) + turn.z * (reach - 6.0) - from), from)
	hall.add_child(beam)
	var halo: OmniLight3D = hall.lamp(at + turn.z * 2.6, light, energy * 0.5, 9.0)
	halo.light_volumetric_fog_energy = 0.4
