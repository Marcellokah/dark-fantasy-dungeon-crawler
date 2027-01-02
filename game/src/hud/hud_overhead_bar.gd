class_name HudOverheadBar
extends HudBar
## The bar above the head of one enemy. Not drawn at all where it would not fit on the screen, or where
## a wall hides the head.

var enemy: Node3D
var shown: HudEnemyBar
## From the camera, for the order of the bars.
var distance: float = 0.0

var _height: float
var _overhead: float


## The height is that of the enemy, the bar floats this much above it.
func _init(rules: HudRules, followed: Node3D, health: Health, height: float, overhead: float) -> void:
	enemy = followed
	shown = HudEnemyBar.new(rules, health)
	_height = height
	_overhead = overhead
	length = shown.bar.length()


func follow(camera: CombatCamera, delta: float) -> void:
	shown.targeted = camera.locked_target() == enemy
	shown.advance(delta)
	show_health(shown.bar)
	modulate.a = shown.opacity()
	var head: Vector3 = enemy.get_global_transform_interpolated().origin + Vector3.UP * _height
	distance = camera.global_position.distance_to(head)
	var place: Vector3 = head + Vector3.UP * _overhead
	visible = modulate.a > 0.0 and not camera.is_position_behind(place)
	if not visible:
		return
	position = (camera.unproject_position(place) - Vector2(size.x / 2.0, size.y)).round()
	visible = get_viewport_rect().encloses(Rect2(position, size)) and (shown.targeted or _sees(camera, head))


func _sees(camera: CombatCamera, head: Vector3) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			camera.global_position, head, camera.wall_mask)
	return camera.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
