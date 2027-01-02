class_name HitSounds
extends RefCounted
## Which sounds tell the outcome of a strike. The panting is not one of them, see Panting.

enum Impact { NONE, BONE, STAB, ARMOR, BLOCK, PARRY, GUARD_BREAK }
enum Voice { NONE, GRUNT, LAST_BREATH }


## The player's strike reached an enemy.
static func of_hit(riposte: bool) -> Impact:
	return Impact.STAB if riposte else Impact.BONE


## A strike reached the player.
static func of_defence(result: Defender.Result) -> Impact:
	match result:
		Defender.Result.HURT:
			return Impact.ARMOR
		Defender.Result.BLOCKED:
			return Impact.BLOCK
		Defender.Result.PARRIED:
			return Impact.PARRY
		Defender.Result.GUARD_BROKEN:
			return Impact.GUARD_BREAK
	return Impact.NONE


## Only wounds have a voice. A deadly one has the last breath instead of a grunt.
static func voice(result: Defender.Result, dead: bool) -> Voice:
	if result != Defender.Result.HURT:
		return Voice.NONE
	return Voice.LAST_BREATH if dead else Voice.GRUNT
