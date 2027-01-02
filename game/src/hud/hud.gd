class_name Hud
extends CanvasLayer
## The HUD on the screen: health and stamina in the corner, and the health of the enemies above their
## heads. It only reads the game, and takes no key and no click.

@export var rules: HudRules = HudRules.new()
@export var look: HudLook

@export_group("Layout")
## In HUD pixels.
@export_range(6, 40) var margin: int = 7
@export_range(0, 20) var gap: int = 1
@export_range(1, 20) var enemy_thickness: int = 2
## In metres, above the head of an enemy.
@export_range(0.0, 2.0, 0.05, "suffix:m") var overhead: float = 0.25

## With an open menu what can be seen stays, and the rest stays hidden.
var menu_open: bool = false
var pursuit: HudPursuit = HudPursuit.new()

var _player: Player = null
var _camera: CombatCamera = null
var _health: HudHealthBar = null
var _visibility: HudVisibility = null

@onready var _enemy_bars: Control = $Enemies
@onready var _fixed: Control = $Fixed
@onready var _health_bar: HudBar = $Fixed/Health
@onready var _stamina_bar: HudBar = $Fixed/Stamina


func _ready() -> void:
	# After the camera, so the bars stay above the heads.
	process_priority = 20
	_health_bar.modulate.a = 0.0
	_stamina_bar.modulate.a = 0.0
	get_viewport().size_changed.connect(_arrange)
	_arrange()


## Call it after both are in the scene.
func show_player(player: Player, camera: CombatCamera) -> void:
	_player = player
	_camera = camera
	_health = HudHealthBar.new(rules, player.health)
	_visibility = HudVisibility.new(rules, _health, player.stamina, pursuit)


## The bar lasts until the enemy leaves the scene. The height is that of the enemy in metres.
func add_enemy(enemy: Node3D, brain: EnemyBrain, height: float = 1.8) -> void:
	var bar: HudOverheadBar = HudOverheadBar.new(rules, enemy, brain.health, height, overhead)
	bar.look = look
	bar.thickness = enemy_thickness
	bar.visible = false
	_enemy_bars.add_child(bar)
	pursuit.add(brain)
	enemy.tree_exiting.connect(_remove_enemy.bind(bar, brain), CONNECT_ONE_SHOT)


## Something happened that the HUD shows: another potion, a drink, a skill, a new effect or embers.
func notify() -> void:
	if _visibility != null:
		_visibility.notify()


func _process(delta: float) -> void:
	_enemy_bars.visible = is_instance_valid(_player) and is_instance_valid(_camera)
	_fixed.visible = _enemy_bars.visible
	if not _fixed.visible:
		return
	_health.advance(delta)
	_visibility.target_locked = _camera.locked_target() != null
	_visibility.menu_open = menu_open
	_visibility.advance(delta)
	_health_bar.show_health(_health)
	_health_bar.modulate.a = _visibility.health_opacity()
	var stamina: Stamina = _player.stamina
	_stamina_bar.length = rules.bar_length(stamina.maximum())
	_stamina_bar.filled = HudRules.filled(stamina.current, stamina.maximum(), _stamina_bar.length)
	_stamina_bar.modulate.a = _visibility.stamina_opacity()
	_follow_enemies(delta)


func _follow_enemies(delta: float) -> void:
	var bars: Array[HudOverheadBar] = []
	for bar: HudOverheadBar in _enemy_bars.get_children():
		bar.follow(_camera, delta)
		bars.append(bar)
	# The closest is drawn last, over the others.
	bars.sort_custom(func(a: HudOverheadBar, b: HudOverheadBar) -> bool: return a.distance > b.distance)
	for index: int in bars.size():
		if bars[index].get_index() != index:
			_enemy_bars.move_child(bars[index], index)


func _remove_enemy(bar: HudOverheadBar, brain: EnemyBrain) -> void:
	pursuit.remove(brain)
	if is_instance_valid(bar):
		# Not only at the end of the frame, it must not follow an enemy that is gone.
		if bar.get_parent() != null:
			bar.get_parent().remove_child(bar)
		bar.queue_free()


func _arrange() -> void:
	var pixel: int = HudScale.pixel(int(_fixed.get_viewport_rect().size.y))
	_health_bar.position = Vector2.ONE * margin * pixel
	_stamina_bar.position = _health_bar.position + Vector2.DOWN * (_health_bar.outer_size().y + gap) * pixel
