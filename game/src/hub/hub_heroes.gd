class_name HubHeroes
extends RefCounted
## Who controls which hero in the Hub, and so who kneels at their place. Needs no scene.
## Players are told apart by a number. Two of them may control the same hero.

## Somebody controls another hero, or left.
signal changed

var _roster: CharacterRoster
var _controlled: Dictionary[int, CharacterData] = {}


func _init(roster: CharacterRoster) -> void:
	_roster = roster


## The hero this player controls, or null.
func hero_of(player: int) -> CharacterData:
	return _controlled.get(player)


## Whether choosing would change anything: the hero is ready, and the player does not control it yet.
func can_choose(player: int, hero: CharacterData) -> bool:
	return hero != null and hero.ready_to_play and _roster.characters.has(hero) and hero != hero_of(player)


## Also the way to give a player the first hero. Returns false if nothing changed.
func choose(player: int, hero: CharacterData) -> bool:
	if not can_choose(player, hero):
		return false
	_controlled[player] = hero
	changed.emit()
	return true


func leave(player: int) -> void:
	if _controlled.erase(player):
		changed.emit()


## Whether the place of the hero is empty.
func is_away(hero: CharacterData) -> bool:
	return _controlled.values().has(hero)


## Everybody whose place is not empty, in the order of the roster.
func kneeling() -> Array[CharacterData]:
	return _roster.characters.filter(func(hero: CharacterData) -> bool: return not is_away(hero))
