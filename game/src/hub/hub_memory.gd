class_name HubMemory
extends RefCounted
## What the Hub remembers between two starts of the game: the latest hero, the latest weapon of each hero, and
## the trophies of the fallen bosses. Part of LastingProgress, which saves it at every change. Needs no scene.

signal changed

## The hero the player controlled last. Never null.
var hero: CharacterData:
	get:
		return _rules.roster.find(_hero)

var _rules: HubRules
var _weapons: WeaponCollection
var _hero: StringName
## Only what was really chosen, by hero. Everybody else holds the first weapon.
var _chosen_weapons: Dictionary[StringName, StringName] = {}
var _fallen: Array[StringName] = []


func _init(rules: HubRules, weapons: WeaponCollection) -> void:
	_rules = rules
	_weapons = weapons
	_hero = rules.first_hero.id


## Whether somebody is ready to be played is decided by HubHeroes. Returns false if nothing changed.
func choose_hero(whom: CharacterData) -> bool:
	if not _is_known(whom) or whom.id == _hero:
		return false
	_hero = whom.id
	changed.emit()
	return true


## The latest weapon of this hero, always an unlocked one.
func weapon_of(whom: CharacterData) -> NamedEntry:
	for weapon: NamedEntry in whom.weapons:
		if weapon.id == _chosen_weapons.get(whom.id):
			return weapon
	return whom.weapons[0]


## Only an unlocked weapon of this hero can be chosen. Returns false if nothing changed.
func choose_weapon(whom: CharacterData, weapon: StringName) -> bool:
	if not _can_hold(whom, weapon) or weapon_of(whom).id == weapon:
		return false
	_chosen_weapons[whom.id] = weapon
	changed.emit()
	return true


## Call it when the boss of a zone dies. Returns true only for the first time, when a new trophy is on the wall.
func defeat_boss(zone: StringName) -> bool:
	if not _rules.zones.has(zone) or _fallen.has(zone):
		return false
	_fallen.append(zone)
	changed.emit()
	return true


func has_trophy(zone: StringName) -> bool:
	return _fallen.has(zone)


## The zones whose boss has fallen, in the order of their places on the wall.
func trophies() -> Array[StringName]:
	return _rules.zones.filter(has_trophy)


## How many candles burn in the hall, without those of the altar.
func candles() -> int:
	return _rules.first_candles + _fallen.size() * _rules.candles_per_trophy


## Plain data that survives JSON.
func to_dict() -> Dictionary[String, Variant]:
	var chosen: Dictionary[String, String] = {}
	for id: StringName in _chosen_weapons:
		chosen[String(id)] = String(_chosen_weapons[id])
	return {"hero": String(_hero), "weapons": chosen, "trophies": trophies().map(func(zone: StringName) -> String: return zone)}


## Rebuilds the saved memory, or returns null when the data is damaged. What is missing, unknown or locked by now
## counts as never chosen or never won: it is not worth losing the whole save.
static func from_dict(data: Dictionary, rules: HubRules, weapons: WeaponCollection) -> HubMemory:
	var saved_hero: Variant = data.get("hero", "")
	var saved_weapons: Variant = data.get("weapons", {})
	var saved_trophies: Variant = data.get("trophies", [])
	if not saved_hero is String or not saved_weapons is Dictionary or not saved_trophies is Array:
		return null
	var result: HubMemory = HubMemory.new(rules, weapons)
	result.choose_hero(rules.roster.find(StringName(saved_hero)))
	for id: String in saved_weapons:
		if not saved_weapons[id] is String:
			return null
		result.choose_weapon(rules.roster.find(StringName(id)), StringName(saved_weapons[id]))
	for zone: Variant in saved_trophies:
		if not zone is String:
			return null
		result.defeat_boss(StringName(zone))
	return result


func _is_known(whom: CharacterData) -> bool:
	return whom != null and _rules.roster.find(whom.id) != null


func _can_hold(whom: CharacterData, weapon: StringName) -> bool:
	return _is_known(whom) and _weapons.is_unlocked(weapon) \
			and whom.weapons.any(func(entry: NamedEntry) -> bool: return entry.id == weapon)
