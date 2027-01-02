class_name CharacterRoster
extends Resource
## Every character, ready or not, in the order the Hub shows them.

@export var characters: Array[CharacterData] = []


## The character with this id, or null.
func find(id: StringName) -> CharacterData:
	for character: CharacterData in characters:
		if character.id == id:
			return character
	return null
