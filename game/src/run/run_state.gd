class_name RunState
extends RefCounted
## One run for one or two players: where they are, what they earn, and how it ends. Nothing of it is saved,
## only the XP and the boss essence. Areas, rooms and doors count from 0, as in RunPlan.

## The players have already lost what does not outlive a run.
signal ended(result: Result)

enum Result { RUNNING, WON, LOST }

const RUN_RULES: RunRules = preload("res://src/run/run_rules.tres")
const DOOR_RULES: DoorRules = preload("res://src/run/door_rules.tres")
const REWARD_RULES: RewardRules = preload("res://src/run/reward_rules.tres")
const ENCOUNTER_RULES: EncounterRules = preload("res://src/rooms/encounter_rules.tres")

var result: Result = Result.RUNNING
var players: Array[RunPlayer]
var plan: RunPlan
var doors: DoorPlan
var plants: PlantPlan

## The room reached last, and the door that was chosen before it.
var area: int = 0
var room: int = 0
var door: int = 0
var zone: StringName


func _init(run_seed: int, run_players: Array[RunPlayer]) -> void:
	players = run_players
	plan = RunPlan.new(RUN_RULES, run_seed)
	doors = DoorPlan.new(DOOR_RULES, plan)
	plants = PlantPlan.new(REWARD_RULES, RunPlayer.BREWING, DOOR_RULES, plan, doors)
	zone = plan.first_zone()
	for player: RunPlayer in players:
		player.revival.fell.connect(_end_if_nobody_stands)


func room_kind() -> RunRules.Room:
	return plan.rooms(area)[room]


## What grows in this room, for all players together.
func room_plants() -> Array[Plant]:
	return plants.plants(area, room, door, players.size())


## Goes through one of the doors that lead on. After a boss they lead to the two next zones.
## Do not call it for walking back and returning: a rest room would end the food eaten in it.
func enter_next_room(through: int = 0) -> void:
	if result != Result.RUNNING:
		return
	if room_kind() == RunRules.Room.BOSS:
		zone = plan.next_zones(area)[through]
		area += 1
		room = 0
		# The zone door is the only way into the first room.
		door = 0
	else:
		room += 1
		door = through
	if room_kind() == RunRules.Room.REST:
		for player: RunPlayer in players:
			player.rest()


## Call the next three at the moment of the death. share: the value of this enemy in Encounter.rewards.
func reward_enemy(share: int) -> Reward:
	return _give(REWARD_RULES.enemy(share))


func reward_elite() -> Reward:
	return _give(REWARD_RULES.elite(ENCOUNTER_RULES.elite_reward, players.size()))


## The last boss also ends the run.
func reward_boss() -> Reward:
	var last: bool = area == RunRules.AREAS - 1
	var reward: Reward = _give(REWARD_RULES.boss(last, players.size()))
	if last:
		_end(Result.WON)
	return reward


## Everyone gets all of it, also who is on the ground or dead. After the end nobody gets anything.
func _give(reward: Reward) -> Reward:
	if result != Result.RUNNING:
		return Reward.new()
	for player: RunPlayer in players:
		player.gain(reward)
	return reward


func _end_if_nobody_stands() -> void:
	if not players.any(func(player: RunPlayer) -> bool: return player.is_standing()):
		_end(Result.LOST)


func _end(how: Result) -> void:
	if result != Result.RUNNING:
		return
	result = how
	for player: RunPlayer in players:
		player.lose_everything()
	ended.emit(result)
