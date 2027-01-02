class_name SoundPicker
extends RefCounted
## Picks the variant and the pitch of the next sound. The same variant never comes twice in a row.

var random: RandomNumberGenerator = RandomNumberGenerator.new()
var _last: Dictionary[SoundSet, int] = {}


## The place of the variant in the set, or -1 when the set is empty.
func next_variant(sounds: SoundSet) -> int:
	var count: int = sounds.variants.size()
	if count == 0:
		return -1
	var index: int = 0
	if count > 1:
		if _last.has(sounds):
			# One of the others, all equally likely.
			index = (_last[sounds] + random.randi_range(1, count - 1)) % count
		else:
			index = random.randi_range(0, count - 1)
	_last[sounds] = index
	return index


func next_pitch(sounds: SoundSet) -> float:
	return random.randf_range(1.0 - sounds.pitch_spread, 1.0 + sounds.pitch_spread)
