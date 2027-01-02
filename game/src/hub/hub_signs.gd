class_name HubSigns
extends RefCounted
## Shows from afar that there is something to spend: whether the forge glows and the altar burns. Needs no scene.


## Whether any weapon of this hero can be unlocked or upgraded with the boss essence at hand.
static func forge_glows(progress: LastingProgress, hero: CharacterData) -> bool:
	var weapons: WeaponCollection = progress.weapons
	return hero.weapons.any(func(weapon: NamedEntry) -> bool:
		return weapons.unlock_problem(weapon.id) == WeaponCollection.Problem.NONE \
				or weapons.upgrade_problem(weapon.id) == WeaponCollection.Problem.NONE)


## Whether this hero has enough skill points for the next skill or for a variant of a known one.
static func altar_burns(progress: LastingProgress, hero: CharacterData) -> bool:
	var character: CharacterProgress = progress.character(hero.id)
	# The last one looked at is the next skill.
	return range(character.unlocked_skills + 1).any(func(skill: int) -> bool:
		return character.can_unlock(skill) or character.can_buy_variant(skill))
