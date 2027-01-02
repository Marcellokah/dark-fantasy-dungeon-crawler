class_name RoomGenerator
extends RefCounted
## Makes the fighting rooms of a run, and checks each of them against the rules.
## Areas, rooms and doors count from 0, as in RunPlan.

## Places of the groups in the simple room, from the closest to the farthest.
const _FALLBACK_SPOTS: Array[Vector2i] = [Vector2i(5, 17), Vector2i(22, 19), Vector2i(5, 33), Vector2i(22, 35)]

var _layout_rules: LayoutRules
var _placement_rules: PlacementRules
var _run: RunPlan
var _layouts: LayoutPlan
var _encounters: EncounterPlan


func _init(run: RunPlan, encounter_rules: EncounterRules, layout_rules: LayoutRules,
		placement_rules: PlacementRules) -> void:
	_run = run
	_layout_rules = layout_rules
	_placement_rules = placement_rules
	_layouts = LayoutPlan.new(layout_rules, run)
	_encounters = EncounterPlan.new(encounter_rules, run)


## The room behind one door. Null if the pool has no enemies for it.
func generate(area: int, room: int, door: int, hard: bool, players: int, pool: Array[EnemyKind]) -> GeneratedRoom:
	var result: GeneratedRoom = GeneratedRoom.new()
	result.encounter = _encounters.encounter(area, room, door, hard, players, pool)
	if result.encounter == null:
		return null
	var has_elite: bool = _run.rooms(area)[room] == RunRules.Room.ELITE
	var random: RandomNumberGenerator = _run.room_random(area, room, door, &"placement")
	for attempt: int in _placement_rules.layouts:
		result.layout = _layouts.layout(area, room, door, attempt)
		var furnisher: RoomFurnisher = RoomFurnisher.new(
			result.layout, _placement_rules, _layout_rules.passage, random)
		result.placement = furnisher.furnish(result.encounter.group_sizes, has_elite, room == 0)
		if result.placement != null and problems(result).is_empty():
			return result
		result.failures += 1
	_use_fallback(result, _layouts.shape(area, room), has_elite, random)
	return result


## The rules this room breaks, in words.
func problems(room: GeneratedRoom) -> Array[String]:
	return LayoutCheck.problems(room.layout, _layout_rules) \
		+ PlacementCheck.problems(room.layout, room.placement, _placement_rules)


## An empty rectangle of the largest size, with fixed places.
func _use_fallback(
		result: GeneratedRoom, shape: RoomLayout.Shape, has_elite: bool, random: RandomNumberGenerator) -> void:
	result.is_fallback = true
	result.layout = LayoutBuilder.plain(shape, _layout_rules.largest_room)
	var furnisher: RoomFurnisher = RoomFurnisher.new(result.layout, _placement_rules, _layout_rules.passage, random)
	result.placement = furnisher.furnish_at(_FALLBACK_SPOTS, result.encounter.group_sizes, has_elite)
