class_name CryptStage
extends RefCounted
## Adds the hall in the chosen look, and its screen effect, to a scene.

const SCREEN: Shader = preload("res://prototypes/crypt/pixel_screen.gdshader")


static func build(parent: Node) -> void:
	parent.add_child(CryptLevelPainted.new() if CryptLook.painted() else CryptLevel.new())
	if not CryptLook.painted():
		return
	var layer: CanvasLayer = CanvasLayer.new()
	# Below the HUD, so the text stays sharp.
	layer.layer = 0
	var cover: ColorRect = ColorRect.new()
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SCREEN
	cover.material = material
	layer.add_child(cover)
	parent.add_child(layer)
