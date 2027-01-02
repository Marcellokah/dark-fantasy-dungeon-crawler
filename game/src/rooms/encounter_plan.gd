class_name EncounterPlan
extends RefCounted
## Buys the enemies of a room from its points. Areas, rooms and doors count from 0, as in RunPlan.

var _rules: EncounterRules
var _run: RunPlan


func _init(rules: EncounterRules, run: RunPlan) -> void:
	_rules = rules
	_run = run


## How many points the enemies of a normal or an elite room cost together.
func budget(area: int, room: int, hard: bool, players: int) -> int:
	var rooms: Array[RunRules.Room] = _run.rooms(area)
	var points: int = 0
	if rooms[room] == RunRules.Room.ELITE:
		points = _rules.beside_elite[area]
	elif room == 0:
		points = _rules.opening[area]
	elif rooms[room + 1] == RunRules.Room.REST:
		points = _rules.hard_peak[area] if hard else _rules.peak[area]
	else:
		points = _rules.hard_middle[area] if hard else _rules.middle[area]
	if players == 1:
		return points
	return mini(ceili(points * _rules.points_together), _rules.max_points_together)


## The enemies behind one door of a normal or an elite room. pool: the kinds that live in the zone.
## Null if the points cannot be spent exactly on them.
func encounter(area: int, room: int, door: int, hard: bool, players: int, pool: Array[EnemyKind]) -> Encounter:
	var random: RandomNumberGenerator = _run.room_random(area, room, door, &"enemies")
	var elite: bool = _run.rooms(area)[room] == RunRules.Room.ELITE
	var points: int = budget(area, room, hard, players)
	var kinds: Array[EnemyKind] = pool.filter(
		func(kind: EnemyKind) -> bool: return kind.points <= _rules.max_kind_points[area])
	var count: Vector2i = _rules.count_alone if players == 1 else _rules.count_together
	if elite:
		count = Vector2i.ONE * (_rules.beside_elite_alone if players == 1 else _rules.beside_elite_together)
	var result: Encounter = Encounter.new()
	if room == 0:
		result.enemies = _buy_one_kind(kinds, count, points, random)
	else:
		result.enemies = _buy(kinds, count, points, random)
	if result.enemies.is_empty():
		push_error("No enemies for %d points in area %d" % [points, area])
		return null
	# In the first room of an area a lone enemy teaches what lives here.
	var max_groups: int = _rules.max_groups - 1 if elite else _rules.max_groups
	result.group_sizes = _groups(result.enemies.size(), max_groups, room == 0, random)
	result.rewards = split(_rules.beside_elite_reward if elite else _rules.normal_room_reward, result.enemies.size())
	return result


## Shares a reward equally. What is left goes to the first ones, one each.
static func split(total: int, among: int) -> Array[int]:
	var shares: Array[int] = []
	for i: int in among:
		@warning_ignore("integer_division")
		shares.append(total / among + (1 if i < total % among else 0))
	return shares


func _buy_one_kind(
		kinds: Array[EnemyKind], count: Vector2i, points: int, random: RandomNumberGenerator) -> Array[EnemyKind]:
	var enemies: Array[EnemyKind] = []
	# The first one stands alone, the others have to fit into the groups that are left.
	var most: int = mini(count.y, 1 + _rules.max_group_size * (_rules.max_groups - 1))
	var fitting: Array[EnemyKind] = kinds.filter(func(kind: EnemyKind) -> bool:
		@warning_ignore("integer_division")
		var amount: int = points / kind.points
		return points % kind.points == 0 and amount >= count.x and amount <= most)
	if fitting.is_empty():
		return enemies
	var chosen: EnemyKind = fitting[random.randi_range(0, fitting.size() - 1)]
	@warning_ignore("integer_division")
	enemies.resize(points / chosen.points)
	enemies.fill(chosen)
	return enemies


func _buy(kinds: Array[EnemyKind], count: Vector2i, points: int, random: RandomNumberGenerator) -> Array[EnemyKind]:
	var enemies: Array[EnemyKind] = []
	var amounts: Array = range(count.x, count.y + 1).filter(
		func(amount: int) -> bool: return _can_spend(kinds, amount, points))
	if amounts.is_empty():
		return enemies
	var amount: int = amounts[random.randi_range(0, amounts.size() - 1)]
	while enemies.size() < amount:
		var left: int = amount - enemies.size() - 1
		var fitting: Array[EnemyKind] = kinds.filter(
			func(kind: EnemyKind) -> bool: return _can_spend(kinds, left, points - kind.points))
		var chosen: EnemyKind = fitting[random.randi_range(0, fitting.size() - 1)]
		enemies.append(chosen)
		points -= chosen.points
	return enemies


## Whether exactly this many enemies can cost exactly this many points.
func _can_spend(kinds: Array[EnemyKind], amount: int, points: int) -> bool:
	if amount == 0:
		return points == 0
	var prices: Dictionary[int, bool] = {}
	for kind: EnemyKind in kinds:
		prices[kind.points] = true
	var sums: Dictionary[int, bool] = {0: true}
	for i: int in amount:
		var next: Dictionary[int, bool] = {}
		for sum: int in sums:
			for price: int in prices:
				next[sum + price] = true
		sums = next
	return sums.has(points)


func _groups(amount: int, max_groups: int, lone_first: bool, random: RandomNumberGenerator) -> Array[int]:
	var sizes: Array[int] = []
	while amount > 0:
		var smallest: int = maxi(1, amount - _rules.max_group_size * (max_groups - sizes.size() - 1))
		var size: int = random.randi_range(smallest, mini(_rules.max_group_size, amount))
		if lone_first and sizes.is_empty():
			size = 1
		sizes.append(size)
		amount -= size
	return sizes
