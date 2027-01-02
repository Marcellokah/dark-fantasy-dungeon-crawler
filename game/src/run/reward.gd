class_name Reward
extends RefCounted
## What one enemy gives when it dies. Every player gets the XP, the embers and the boss essence in full.
## The items lie on the floor for whoever takes them, so their number already counts all players.

var xp: int = 0
var embers: int = 0
var essence: int = 0
var runes: int = 0
var armor: int = 0
## No piece of the armor is worse than this.
var armor_minimum: ItemRules.Rarity = ItemRules.Rarity.COMMON
