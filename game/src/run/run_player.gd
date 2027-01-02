class_name RunPlayer
extends RefCounted
## One player during a run: the values, the health and everything carried. It outlives the scenes, so give
## its sheet and health to every new Player node with Player.use_stats().

const BREWING: BrewingRules = preload("res://src/brewing/brewing_rules.tres")
const EMBER_RULES: EmberRules = preload("res://src/run/ember_rules.tres")

## The level and the weapon as they were at the start: what is gained in a run counts from the next one.
var character: CharacterData
var weapon: StringName
var sheet: StatSheet
var health: Health
## Also tells whether the player stands. Alone nobody can help, so then the fall is the end.
var revival: Revival

var embers: Embers
var inventory: Inventory
var pouch: PlantPouch = PlantPouch.new()
var belt: PotionBelt = PotionBelt.new(BREWING)
var foods: FoodEffects
var potions: PotionEffects
var cooking: Cooking
## Advance it in the physics step. It also advances the potions.
var drinking: Drinking

var _lasting: LastingProgress


## The character has to exist, and the weapon has to be one of its unlocked ones.
func _init(lasting: LastingProgress, character_id: StringName, weapon_id: StringName) -> void:
	_lasting = lasting
	character = LastingProgress.ROSTER.find(character_id)
	weapon = weapon_id
	sheet = StatSheet.new(character.base_stats())
	sheet.add(CharacterProgress.LEVEL_SOURCE, lasting.character(character_id).level_modifiers())
	sheet.add(WeaponCollection.DAMAGE_SOURCE, lasting.weapons.damage_modifiers(weapon))
	# After the lasting bonuses, so that it starts full.
	health = Health.new(sheet)
	revival = Revival.new(sheet, health)
	embers = Embers.new(sheet, health, EMBER_RULES)
	inventory = Inventory.new(sheet)
	foods = FoodEffects.new(sheet, health, BREWING)
	potions = PotionEffects.new(sheet, health)
	cooking = Cooking.new(pouch, belt, foods, BREWING)
	drinking = Drinking.new(belt, potions, BREWING)


func is_standing() -> bool:
	return revival.state == Revival.State.STANDING


## XP and boss essence are saved at once. The items of the reward lie on the floor, they are not in here.
func gain(reward: Reward) -> void:
	_lasting.character(character.id).gain_xp(reward.xp)
	_lasting.weapons.gain_essence(reward.essence)
	embers.gain(reward.embers)


## What a new rest room does by itself. It does not heal.
func rest() -> void:
	# The penalty first: otherwise the lower maximum would cost health that fits into the normal one.
	revival.rest()
	foods.wear_off()


## The end of the run. XP and boss essence stay.
func lose_everything() -> void:
	drinking.interrupt()
	potions.clear()
	foods.wear_off()
	belt.clear()
	pouch.clear()
	inventory.clear()
	embers.clear()
