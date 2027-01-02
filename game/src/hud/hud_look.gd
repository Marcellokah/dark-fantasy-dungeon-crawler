class_name HudLook
extends Resource
## The colors of the mossy stone and of everything that fills it. The same in every zone.

@export_group("Stone")
@export var outline: Color = Color("0d0b0a")
## From light to dark: lit edge, face, shaded edge.
@export var stone: PackedColorArray = ["8b8378", "625c54", "3d3934"]
@export var crack: Color = Color("1c1917")
## From light to dark.
@export var moss: PackedColorArray = ["7d8a38", "535f27"]
## The dark inside of the frame, in the shadow of the upper edge and below it.
@export var hollow: PackedColorArray = ["0a0808", "1a1513"]

@export_group("Fillings")
## From light to dark: upper edge, face, blotches, lower edge.
@export var health: PackedColorArray = ["b8402f", "9a221d", "7a1a18", "5c1213"]
@export var stamina: PackedColorArray = ["8a9c3c", "64772b", "4c5e24", "39481d"]
## The lost part of the health.
@export var lost: PackedColorArray = ["dcb878", "cda662", "b48c4c", "94713b"]

@export_group("Wear")
@export var texture_seed: int = 125
## The chance of each in every eight pixels along an edge.
@export_range(0.0, 1.0, 0.05) var crack_rate: float = 0.45
@export_range(0.0, 1.0, 0.05) var chip_rate: float = 0.4
@export_range(0.0, 1.0, 0.05) var moss_rate: float = 0.4
## Less grows on the upper edge, which the light dries out.
@export_range(0.0, 1.0, 0.05) var top_moss_share: float = 0.4
## The shortest and the longest patch of moss, in HUD pixels.
@export var moss_length: Vector2i = Vector2i(2, 5)
## The chance that a dark blotch begins at a pixel of a filling.
@export_range(0.0, 1.0, 0.01) var blotch_rate: float = 0.16


## Every color the HUD stone may contain.
func colors() -> Array[Color]:
	var all: Array[Color] = [outline, crack]
	for tones: PackedColorArray in [stone, moss, hollow, health, stamina, lost] as Array[PackedColorArray]:
		all.append_array(Array(tones))
	return all
