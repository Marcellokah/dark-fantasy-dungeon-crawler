class_name HubPlace
extends RefCounted
## Something in the Hub that the player can use with the button, and what is written there.
## The training dummy is not one of them: it is used by hitting it.

enum Kind { HERO, FORGE, ALTAR, LIFT }

const COMING_SOON: String = "coming soon"
const NAMES: Dictionary[Kind, String] = {
	Kind.FORGE: "Forge", Kind.ALTAR: "Altar", Kind.LIFT: "Chain Lift",
}

var kind: Kind
var position: Vector3
## Whose place it is, or null.
var hero: CharacterData = null


func _init(place_kind: Kind, at: Vector3) -> void:
	kind = place_kind
	position = at


static func for_hero(whose: CharacterData, at: Vector3) -> HubPlace:
	var place: HubPlace = HubPlace.new(Kind.HERO, at)
	place.hero = whose
	return place


func label() -> String:
	return hero.display_name if hero != null else NAMES.get(kind, "")


## Why it cannot be used yet. Empty if it can.
func notice() -> String:
	return COMING_SOON if hero != null and not hero.ready_to_play else ""
