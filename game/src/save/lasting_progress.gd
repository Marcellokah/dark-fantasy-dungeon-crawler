class_name LastingProgress
extends RefCounted
## Everything that outlives a run: the progress of every character, the shared weapon collection, and what the
## Hub remembers.
## SaveGame.load_progress() returns one that saves itself at every gain and purchase. Keep that object for as
## long as its parts are in use: a character, weapon collection or Hub memory alone does not save.

## The change is still here, but not in the file. The next change, or save_now(), tries again.
signal save_failed(error: Error)

const ROSTER: CharacterRoster = preload("res://src/progression/character_roster.tres")
const PROGRESSION_RULES: ProgressionRules = preload("res://src/progression/progression_rules.tres")
const WEAPON_RULES: WeaponRules = preload("res://src/weapons/weapon_rules.tres")
const HUB_RULES: HubRules = preload("res://src/hub/hub_rules.tres")

## The scene the save starts with.
var level_path: String
## Boss essence and weapons, shared by all characters.
var weapons: WeaponCollection:
	get:
		return _weapons
## The latest hero, the latest weapon of each hero, and the trophies of the fallen bosses.
var hub: HubMemory:
	get:
		return _hub
## The result of the latest save.
var last_error: Error:
	get:
		return _last_error

## SaveGame.new_games() at loading. A later new game makes this progress outdated.
var loaded_in: int:
	get:
		return _loaded_in

## Progress with changes that the end of the frame will write, in the order of the first change.
static var _waiting: Array[LastingProgress] = []

var _characters: Dictionary[StringName, CharacterProgress] = {}
var _weapons: WeaponCollection = WeaponCollection.new(WEAPON_RULES)
var _hub: HubMemory = HubMemory.new(HUB_RULES, _weapons)
var _last_error: Error = OK
var _save: SaveGame
var _loaded_in: int = 0


## The empty progress of a new game.
func _init(start_level: String) -> void:
	level_path = start_level
	for data: CharacterData in ROSTER.characters:
		_characters[data.id] = CharacterProgress.new(PROGRESSION_RULES)


## The progress of the character with this id, or null.
func character(id: StringName) -> CharacterProgress:
	return _characters.get(id)


## From now on every change is written into this save: at once, or together at the end of the frame.
func keep_in(save: SaveGame, at_frame_end: bool = false) -> void:
	_save = save
	_loaded_in = save.new_games()
	var on_change: Callable = _save_at_frame_end if at_frame_end else save_now
	for progress: CharacterProgress in _characters.values():
		progress.changed.connect(on_change)
	_weapons.changed.connect(on_change)
	_hub.changed.connect(on_change)


## Writes what waits for the end of the frame. SaveGame calls it before reading, so no change is ever missed.
static func write_waiting() -> void:
	while not _waiting.is_empty():
		var progress: LastingProgress = _waiting.pop_front()
		progress._write()


## Writes everything into the save. ERR_UNCONFIGURED when there is none.
func save_now() -> Error:
	_waiting.erase(self)
	# Older changes first, so they cannot overwrite this one later.
	write_waiting()
	return _write()


## Plain data that survives JSON, without the level.
func to_dict() -> Dictionary[String, Variant]:
	var characters: Dictionary[String, Dictionary] = {}
	for id: StringName in _characters:
		characters[String(id)] = _characters[id].to_dict()
	return {"characters": characters, "weapons": _weapons.to_dict(), "hub": _hub.to_dict()}


## Rebuilds saved progress, or returns null when any part is damaged. A character missing from the data starts
## empty, so adding one later keeps old saves. One that can no longer pay for its skills gets every point back.
## A save from before the Hub has no memory of it, and starts with an empty one.
static func from_dict(data: Dictionary, start_level: String) -> LastingProgress:
	var characters: Variant = data.get("characters")
	var saved_weapons: Variant = data.get("weapons")
	var saved_hub: Variant = data.get("hub", {})
	if not characters is Dictionary or not saved_weapons is Dictionary or not saved_hub is Dictionary:
		return null
	var result: LastingProgress = LastingProgress.new(start_level)
	result._weapons = WeaponCollection.from_dict(saved_weapons, WEAPON_RULES)
	if result._weapons == null:
		return null
	result._hub = HubMemory.from_dict(saved_hub, HUB_RULES, result._weapons)
	if result._hub == null:
		return null
	for id: String in characters:
		if ROSTER.find(id) == null or not characters[id] is Dictionary:
			return null
		var progress: CharacterProgress = CharacterProgress.from_dict(characters[id], PROGRESSION_RULES, true)
		if progress == null:
			return null
		result._characters[StringName(id)] = progress
	return result


## Deferred calls still run when the game quits in this frame. The list keeps the progress alive until then.
func _save_at_frame_end() -> void:
	if not _waiting.has(self):
		_waiting.append(self)
		write_waiting.call_deferred()


func _write() -> Error:
	_last_error = ERR_UNCONFIGURED if _save == null else _save.store(self)
	if _last_error != OK:
		save_failed.emit(_last_error)
	return _last_error
