class_name CharacterData
extends Resource
## One character: names, base values, weapons and skills. How they work lives elsewhere.

@export var id: StringName = &""
@export var display_name: String = ""
## Off while the character is still being made: it is shown in the Hub, but cannot be chosen.
@export var ready_to_play: bool = false
@export_range(1.0, 1000.0) var base_health: float = 100.0
@export_range(1.0, 1000.0) var base_stamina: float = 100.0
## Per second.
@export_range(0.0, 1000.0) var base_stamina_regen: float = 40.0
## The first one is the starting weapon.
@export var weapons: Array[NamedEntry] = []
## In the order they are unlocked. The first one is known from the start.
@export var skills: Array[NamedEntry] = []


## The values to build a StatSheet from, without any level or equipment.
func base_stats() -> Dictionary[StatModifier.Stat, float]:
	return {
		StatModifier.Stat.MAX_HEALTH: base_health,
		StatModifier.Stat.MAX_STAMINA: base_stamina,
		StatModifier.Stat.STAMINA_REGEN: base_stamina_regen,
		StatModifier.Stat.DAMAGE: StatSheet.UNSCALED,
		StatModifier.Stat.SKILL_POWER: StatSheet.UNSCALED,
	}
