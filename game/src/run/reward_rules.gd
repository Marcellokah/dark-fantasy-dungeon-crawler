class_name RewardRules
extends Resource
## The tunable numbers of what a run gives. What the normal enemies give, and the XP and the embers of the
## elite, are in EncounterRules.

@export_group("Elite")
@export_range(0, 100) var elite_essence: int = 1
@export var elite_armor_minimum: ItemRules.Rarity = ItemRules.Rarity.UNCOMMON

@export_group("Boss")
@export_range(0, 1000) var boss_xp: int = 150
## Embers and items of the last boss would be lost at once, so it gives more essence instead.
@export_range(0, 1000) var boss_embers: int = 100
@export_range(0, 100) var boss_essence: int = 3
@export_range(0, 100) var last_boss_essence: int = 5
@export var boss_armor_minimum: ItemRules.Rarity = ItemRules.Rarity.RARE

@export_group("Plants for each player")
## Plants of a normal room, all of the kind shown on its door.
@export_range(0, 10) var normal_plants: int = 1
@export_range(0, 10) var elite_plants: int = 2
## Grows by its own rule: in this many fighting rooms of every area, one for each player.
@export var healing_plant: StringName = &"bloodmoss"
@export_range(0, 5) var healing_rooms: int = 2


## The embers and the XP are the same number.
func enemy(share: int) -> Reward:
	var reward: Reward = Reward.new()
	reward.xp = share
	reward.embers = share
	return reward


## share: EncounterRules.elite_reward.
func elite(share: int, players: int) -> Reward:
	var reward: Reward = enemy(share)
	reward.essence = elite_essence
	_add_items(reward, elite_armor_minimum, players)
	return reward


func boss(last: bool, players: int) -> Reward:
	var reward: Reward = Reward.new()
	reward.xp = boss_xp
	reward.essence = last_boss_essence if last else boss_essence
	if not last:
		reward.embers = boss_embers
		_add_items(reward, boss_armor_minimum, players)
	return reward


func _add_items(reward: Reward, minimum: ItemRules.Rarity, players: int) -> void:
	reward.runes = players
	reward.armor = players
	reward.armor_minimum = minimum
