class_name WaterFeature
extends ZoneFeature
## Dark shallow water on both sides of a dry walkway.

const SURFACE: Shader = preload("res://src/visual/dark_water.gdshader")

## Height of the surface above the floor.
const LEVEL: float = 0.14

@export var color: Color = Color("1a2c24")
@export var walkway_half_width: float = 2.5
@export var flow: float = 0.35


func build(hall: ZoneHall) -> void:
	var width: float = ZoneHall.HALF_WIDTH - walkway_half_width
	var length: float = ZoneHall.NEAR - ZoneHall.FAR
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"flow", flow)
	for side: int in [-1, 1]:
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2(width, length)
		plane.material = material
		var sheet: MeshInstance3D = MeshInstance3D.new()
		sheet.mesh = plane
		sheet.position = Vector3(side * (walkway_half_width + width * 0.5), LEVEL, 0)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hall.add_child(sheet)
		hall.band.box(Vector3(0.25, 0.1875, length), Vector3(side * walkway_half_width, 0.09375, 0), 0.8, true)
