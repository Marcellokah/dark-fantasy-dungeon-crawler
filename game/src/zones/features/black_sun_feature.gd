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
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SUN
	material.set_shader_parameter(&"corona", corona)
	material.set_shader_parameter(&"noise", hall.flame_noise())
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * width
	quad.material = material
	var sun: MeshInstance3D = MeshInstance3D.new()
	sun.name = "BlackSun"
	sun.mesh = quad
	sun.position = Vector3(0, height, ZoneHall.FAR + 0.6)
	sun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall.add_child(sun)
	# One beam down the hall, so every pillar throws its shadow at the players.
	var beam: SpotLight3D = SpotLight3D.new()
	beam.light_color = light
	beam.light_energy = energy
	beam.light_volumetric_fog_energy = 0.35
	beam.spot_range = ZoneHall.NEAR - ZoneHall.FAR + 6.0
	beam.spot_attenuation = 0.5
	beam.spot_angle = 62.0
	beam.shadow_enabled = true
	beam.position = Vector3(0, height, ZoneHall.FAR + 1.0)
	hall.add_child(beam)
	beam.look_at(Vector3(0, 1.5, ZoneHall.NEAR))
	var halo: OmniLight3D = hall.lamp(Vector3(0, height, ZoneHall.FAR + 2.6), light, energy * 0.5, 9.0)
	halo.light_volumetric_fog_energy = 0.4
