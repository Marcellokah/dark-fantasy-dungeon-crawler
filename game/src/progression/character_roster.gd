class_name CharacterRoster
extends Resource
## Every playable character, in the order the Hub shows them.

@export var characters: Array[CharacterData] = []


## The character with this id, or null.
func find(id: StringName) -> CharacterData:
	for character: CharacterData in characters:
		if character.id == id:
			return character
	return null
