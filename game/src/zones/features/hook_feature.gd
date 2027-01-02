class_name HookFeature
extends ZoneFeature
## Chains with butcher hooks under the vault, some still loaded. Nothing hangs into the way.

## Lowest point of anything hanging, above the height of a raised sword.
@export var clearance: float = 2.7
@export var iron: Color = Color("2c2723")
@export var meat: PackedColorArray = [Color("6b2a22"), Color("4e1c19"), Color("8a4a38")]


func build(hall: ZoneHall) -> void:
	var flesh: PaintedMeshBuilder = PaintedMeshBuilder.new(hall.painter.blotches(meat))
	for bay: int in ZoneHall.BAYS:
		for x: float in [-2.9, -1.5, 0.3, 1.7, 3.0]:
			# Nothing can hang where the rib has fallen down.
			if bay == ZoneHall.BROKEN_RIB and absf(x) < ZoneHall.BROKEN_HALF_WIDTH:
				continue
			var at: Vector3 = Vector3(x, 0, ZoneHall.bay_z(bay) + hall.rng.randf_range(-0.2, 0.2))
			_hook(hall, flesh, at, ZoneHall.vault_height(absf(x)))
	hall.add_child(flesh.build(0.6))


func has_piece() -> bool:
	return true


func build_piece(niche: ZoneBuilder, _index: int) -> void:
	var flesh: PaintedMeshBuilder = PaintedMeshBuilder.new(niche.painter.blotches(meat))
	# The beam the chains hang from.
	niche.wall.box(Vector3(0.5, 0.5, 5.0), Vector3(-6.0, 5.75, 0), 0.7)
	for z: float in [-1.6, -0.5, 0.6, 1.7]:
		_hook(niche, flesh, Vector3(-6.0, 0, z), 5.5)
	# All hooks can be empty.
	if not flesh.is_empty():
		niche.add_child(flesh.build(0.6))


## top is where the chain is fixed.
func _hook(hall: ZoneBuilder, flesh: PaintedMeshBuilder, at: Vector3, top: float) -> void:
	var loaded: bool = hall.rng.randf() < 0.55
	var carcass: float = hall.rng.randf_range(0.8, 1.3)
	var hook: float = clearance + (carcass if loaded else 0.0) + hall.rng.randf_range(0.0, 0.5)
	for link: int in ceili((top - hook - 0.2) / 0.16) + 1:
		var wide: bool = link % 2 == 0
		hall.glow_box(Vector3(0.1 if wide else 0.04, 0.14, 0.04 if wide else 0.1), at + Vector3.UP * (hook + 0.2 + link * 0.16), iron, 0.0)
	hall.glow_box(Vector3(0.06, 0.26, 0.06), at + Vector3.UP * (hook + 0.07), iron, 0.0)
	hall.glow_box(Vector3(0.22, 0.06, 0.06), at + Vector3(0.08, hook - 0.03, 0), iron, 0.0)
	if not loaded:
		return
	for part: int in 6:
		var width: float = [0.14, 0.24, 0.42, 0.46, 0.4, 0.22][part]
		flesh.box(Vector3(width, carcass / 6.0, width * 0.62), at + Vector3.UP * (hook - carcass * (part + 0.5) / 6.0), hall.rng.randf_range(0.85, 1.15))
	for rib: int in 4:
		hall.glow_box(Vector3(0.3, 0.03, 0.3), at + Vector3.UP * (hook - carcass * (0.4 + rib * 0.09)), Color("b09a7c"), 0.0)
