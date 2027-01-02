class_name AmbushSetup
extends RefCounted
## Who hides in a room with an ambush, and what gives it away.

enum Sign { FRESH_BLOOD, TOO_MANY_BONES, SCRATCHING, SUDDEN_SILENCE }

var kind: SpecialPlan.Ambush
## Numbers of the enemies that hide, as in the encounter.
var hidden: Array[int] = []
## All of them can be seen or heard before the ambush starts.
var signs: Array[Sign] = []


## The last enemies of the encounter hide, so the first one can always be seen. A group can be split.
static func create(
		of_kind: SpecialPlan.Ambush, enemies: int, rules: FightRules, random: RandomNumberGenerator) -> AmbushSetup:
	var setup: AmbushSetup = AmbushSetup.new()
	setup.kind = of_kind
	if of_kind == SpecialPlan.Ambush.NONE:
		return setup
	setup.hidden.assign(range(enemies - floori(enemies * rules.hidden_share), enemies))
	if setup.hidden.is_empty():
		return setup
	var left: Array = Sign.values()
	for i: int in random.randi_range(rules.signs.x, rules.signs.y):
		setup.signs.append(left.pop_at(random.randi_range(0, left.size() - 1)))
	return setup
