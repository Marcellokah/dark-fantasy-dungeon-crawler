class_name LastingProgress
extends RefCounted
## Everything that outlives a run: the progress of every character and the shared weapon collection.
## SaveGame.load_progress() returns one that saves itself at every gain and purchase. Keep that object for as
## long as its parts are in use: a character or weapon collection alone does not save.

## The change is still here, but not in the file. The next change, or save_now(), tries again.
signal save_failed(error: Error)

const ROSTER: CharacterRoster = preload("res://src/progression/character_roster.tres")
const PROGRESSION_RULES: ProgressionRules = preload("res://src/progression/progression_rules.tres")
const WEAPON_RULES: WeaponRules = preload("res://src/weapons/weapon_rules.tres")

## The scene the save starts with.
var level_path: String
## Boss essence and weapons, shared by all characters.
var weapons: WeaponCollection:
	get:
		return _weapons
## The result of the latest save.
var last_error: Error:
	get:
		return _last_error

var _characters: Dictionary[StringName, CharacterProgress] = {}
var _weapons: WeaponCollection = WeaponCollection.new(WEAPON_RULES)
var _last_error: Error = OK
var _save: SaveGame


## The empty progress of a new game.
func _init(start_level: String) -> void:
	level_path = start_level
	for data: CharacterData in ROSTER.characters:
		_characters[data.id] = CharacterProgress.new(PROGRESSION_RULES)


## The progress of the character with this id, or null.
func character(id: StringName) -> CharacterProgress:
	return _characters.get(id)


## From now on every change is written into this save.
func keep_in(save: SaveGame) -> void:
	_save = save
	for progress: CharacterProgress in _characters.values():
		progress.changed.connect(save_now)
	_weapons.changed.connect(save_now)


## Writes everything into the save. ERR_UNCONFIGURED when there is none.
func save_now() -> Error:
	_last_error = ERR_UNCONFIGURED if _save == null else _save.store(self)
	if _last_error != OK:
		save_failed.emit(_last_error)
	return _last_error


## Plain data that survives JSON, without the level.
func to_dict() -> Dictionary[String, Variant]:
	var characters: Dictionary[String, Dictionary] = {}
	for id: StringName in _characters:
		characters[String(id)] = _characters[id].to_dict()
	return {"characters": characters, "weapons": _weapons.to_dict()}


## Rebuilds saved progress, or returns null when any part is damaged. A character missing from the data starts
## empty, so adding one later keeps old saves. One that can no longer pay for its skills gets every point back.
static func from_dict(data: Dictionary, start_level: String) -> LastingProgress:
	var characters: Variant = data.get("characters")
	var saved_weapons: Variant = data.get("weapons")
	if not characters is Dictionary or not saved_weapons is Dictionary:
		return null
	var result: LastingProgress = LastingProgress.new(start_level)
	result._weapons = WeaponCollection.from_dict(saved_weapons, WEAPON_RULES)
	if result._weapons == null:
		return null
	for id: String in characters:
		if ROSTER.find(id) == null or not characters[id] is Dictionary:
			return null
		var progress: CharacterProgress = CharacterProgress.from_dict(characters[id], PROGRESSION_RULES, true)
		if progress == null:
			return null
		result._characters[StringName(id)] = progress
	return result
