class_name CryptLevelPainted
extends CryptLevel
## The same hall with painted surfaces, carved trims, growth and flat torch light.

var _look: CryptLook = CryptLook.new()


func _ready() -> void:
	super()
	for torch: OmniLight3D in _torches:
		torch.light_color = CryptLook.color(&"torch")
		torch.omni_range = 11.0
		torch.omni_attenuation = 1.15
		torch.light_volumetric_fog_energy = 0.6


func _build_environment() -> void:
	super()
	var env: Environment = (find_children("*", "WorldEnvironment", false, false)[0] as WorldEnvironment).environment
	env.ambient_light_color = CryptLook.color(&"ambient")
	env.ambient_light_energy = CryptLook.number(&"ambient_energy")
	env.background_color = CryptLook.color(&"fog")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.ssil_enabled = false
	env.ssao_intensity = 1.2
	env.glow_intensity = 0.35
	env.glow_bloom = 0.0
	env.volumetric_fog_density = 0.009
	env.volumetric_fog_albedo = CryptLook.color(&"moon")
	env.fog_enabled = true
	env.fog_light_color = CryptLook.color(&"fog")
	env.fog_density = 0.03
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.0
	var moon: SpotLight3D = find_children("*", "SpotLight3D", false, false)[0]
	moon.light_color = CryptLook.color(&"moon")
	moon.light_energy = 14.0
	moon.light_volumetric_fog_energy = 5.0
	moon.spot_angle = 15.0


func _build_floor() -> void:
	var slabs: PaintedBatch = PaintedBatch.new(_look.masonry(&"floor", Vector2i(14, 20), Vector2i(14, 30), 26, 0))
	slabs.box(Vector3(16, 1, NEAR - FAR + 4.0), Vector3(0, -0.5, (NEAR + FAR) * 0.5))
	# Loose slabs stay beside the walking path.
	for i: int in 26:
		var side: int = -1 if i % 2 == 0 else 1
		slabs.box(Vector3(_rng.randi_range(6, 16) / 16.0, 0.125, _rng.randi_range(6, 16) / 16.0), Vector3(side * _rng.randf_range(5.0, 6.6), 0.0, _rng.randf_range(FAR + 1, NEAR - 1)).snappedf(1.0 / 16.0), _rng.randf_range(0.8, 1.1))
	add_child(slabs.build(1.0 - 0.62 * CryptLook.number(&"wet")))
	var earth: PaintedBatch = PaintedBatch.new(_look.dirt())
	for i: int in 16:
		var at: Vector3 = Vector3(_rng.randf_range(-6.0, 6.0), 0.0, _rng.randf_range(FAR + 3, NEAR - 2)).snappedf(1.0 / 16.0)
		# Overlapping flat blocks make a ragged, stepped patch.
		for piece: int in 5:
			var size: Vector3 = Vector3(_rng.randi_range(8, 28) / 16.0, 0.02 + (i * 5 + piece) * 0.0006, _rng.randi_range(8, 28) / 16.0)
			earth.box(size, at + Vector3(_rng.randi_range(-10, 10) / 16.0, 0, _rng.randi_range(-10, 10) / 16.0))
	add_child(earth.build())
	_collider(Vector3(40, 1, 60), Vector3(0, -0.5, 0))


func _build_walls() -> void:
	var middle: float = (NEAR + FAR) * 0.5
	var length: float = NEAR - FAR + 2.0
	var wall: PaintedBatch = PaintedBatch.new(_look.masonry(&"wall", Vector2i(9, 15), Vector2i(12, 28), 46, 26))
	var band: PaintedBatch = PaintedBatch.new(_look.carved_band())
	var shaft: PaintedBatch = PaintedBatch.new(_look.carved_shaft())
	var hanging: PaintedBatch = PaintedBatch.new(_look.hanging())
	for side: int in [-1, 1]:
		var inner: float = side * (HALF_WIDTH + 0.3)
		wall.box(Vector3(1, 9, length), Vector3(inner + side * 0.5, 4.5, middle))
		wall.box(Vector3(0.25, 0.5, length), Vector3(inner - side * 0.125, 0.25, middle), 0.85)
		band.box(Vector3(0.1875, 1, length), Vector3(inner - side * 0.09, 4.5, middle), 0.9, true)
		for i: int in 34:
			var size: Vector3 = Vector3(0.125, _rng.randi_range(5, 10) / 16.0, _rng.randi_range(8, 18) / 16.0)
			wall.box(size, Vector3(inner - side * 0.0625, _rng.randf_range(0.9, 6.0), _rng.randf_range(FAR, NEAR)).snappedf(1.0 / 16.0), _rng.randf_range(0.75, 1.15))
		var z: float = NEAR - 2.3
		while z > FAR + 2.0:
			shaft.box(Vector3(0.375, 4, 1), Vector3(inner - side * 0.1875, 2, z), 0.95, true)
			band.box(Vector3(0.5, 0.5, 1.25), Vector3(inner - side * 0.25, 0.25, z), 0.9, true)
			for card: int in 2:
				if _rng.randf() < 0.75:
					var at: Vector3 = Vector3(inner - side * 0.2, _rng.randf_range(2.6, 5.6), z + _rng.randf_range(-3.6, -1.2))
					hanging.face(at, Vector3.LEFT * side, Vector3.DOWN, Vector2(3, 4))
			z -= 5.4
		_collider(Vector3(1, 12, NEAR - FAR + 4.0), Vector3(side * (HALF_WIDTH + 0.8), 5, middle))
	for end: float in [1.0, -1.0]:
		var z: float = NEAR + 0.1 if end > 0.0 else FAR - 0.1
		wall.box(Vector3(18, 9, 1), Vector3(0, 4.5, z + end * 0.5))
		band.box(Vector3(18, 1, 0.1875), Vector3(0, 4.5, z - end * 0.09), 0.9, true)
		for x: float in [-3.5, 3.5]:
			shaft.box(Vector3(1, 4, 0.375), Vector3(x, 2, z - end * 0.1875), 0.95, true)
		_collider(Vector3(20, 12, 1), Vector3(0, 5, z + end * 0.5))
	add_child(wall.build(1.0 - 0.35 * CryptLook.number(&"wet")))
	add_child(band.build())
	add_child(shaft.build())
	add_child(hanging.build(1.0, true))


func _build_pillars() -> void:
	super()
	# Painted sleeves over the plain pillars keep their colliders and torches.
	var shaft: PaintedBatch = PaintedBatch.new(_look.carved_shaft())
	var band: PaintedBatch = PaintedBatch.new(_look.carved_band())
	var hanging: PaintedBatch = PaintedBatch.new(_look.hanging())
	var z: float = NEAR - 5.0
	while z > FAR + 7.0:
		for side: int in [-1, 1]:
			var x: float = side * 4.3
			shaft.box(Vector3(1.0625, 4.5, 1.0625), Vector3(x, 2.8, z), 1.0, true)
			band.box(Vector3(1.5625, 0.3125, 1.5625), Vector3(x, 0.156, z), 0.85, true)
			band.box(Vector3(1.3125, 0.25, 1.3125), Vector3(x, 0.43, z), 1.0, true)
			band.box(Vector3(1.6875, 0.625, 1.6875), Vector3(x, 5.35, z), 1.0, true)
			if _rng.randf() < 0.6:
				hanging.face(Vector3(x, 3.4, z + 0.57), Vector3.BACK, Vector3.DOWN, Vector2(1.5, 3.4), 1.0, true)
		z -= 5.4
	add_child(shaft.build())
	add_child(band.build())
	add_child(hanging.build(1.0, true))
