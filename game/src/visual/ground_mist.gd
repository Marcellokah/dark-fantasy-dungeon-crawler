class_name GroundMist
extends RefCounted
## Torn mist on the ground, from the mist values of a look. It needs volumetric fog to show.


static func create(look: ZoneLook, size: Vector3, center: Vector3, speed: float) -> FogVolume:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = look.texture_seed
	noise.frequency = 0.06
	var cloud: NoiseTexture3D = NoiseTexture3D.new()
	cloud.width = 48
	cloud.height = 48
	cloud.depth = 48
	cloud.seamless = true
	cloud.noise = noise
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://src/visual/ground_mist.gdshader")
	material.set_shader_parameter(&"color", look.mist_color)
	material.set_shader_parameter(&"density", look.mist_density)
	material.set_shader_parameter(&"height", look.mist_height)
	material.set_shader_parameter(&"glow", look.mist_glow)
	material.set_shader_parameter(&"speed", speed)
	material.set_shader_parameter(&"noise", cloud)
	var mist: FogVolume = FogVolume.new()
	mist.size = size
	mist.position = center
	mist.material = material
	return mist
