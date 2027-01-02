class_name ZoneLook
extends Resource
## Everything that makes one zone look different from the others. Tones run from light to dark.

const CARVING_SIZE: int = 8
const MAX_CHANDELIERS: int = 3

@export var title: String = ""
@export_group("Surfaces")
@export var wall: PackedColorArray = []
@export var floor_tones: PackedColorArray = []
@export var trim: PackedColorArray = []
@export var dirt: PackedColorArray = []
@export var mortar: Color = Color.BLACK
## Relief on trims and pillars: 8 rows of 8 characters, # is raised.
@export var carving: PackedStringArray = []
## 0 is dry, 1 mirrors the torches.
@export_range(0.0, 1.0) var wetness: float = 0.0
@export var texture_seed: int = 41
## Height and width range of wall pieces in texels. Low and wide ones read as planks.
@export var wall_rows: Vector2i = Vector2i(9, 15)
@export var wall_widths: Vector2i = Vector2i(12, 28)
## 1 is cracked, stained and littered, 0 is flawless.
@export_range(0.0, 1.0) var wear: float = 1.0
@export_group("Objects")
@export var tombs: bool = true
## What only this zone has: water, furnaces, ice and so on.
@export var features: Array[ZoneFeature] = []
@export_group("Sound")
## Null means silence.
@export var sounds: ZoneSounds = null
@export_group("Growth")
## Moss, rust or dried blood on the stones.
@export var growth: PackedColorArray = []
@export_range(0.0, 1.0) var growth_cover: float = 0.25
## Hanging vines, webs or roots.
@export var strands: PackedColorArray = []
@export var leaves: PackedColorArray = []
@export_range(0.0, 1.0) var leaf_rate: float = 0.3
@export_range(0.0, 1.0) var hanging_rate: float = 0.75
@export_group("Light")
@export var torch_color: Color = Color.WHITE
## Every n-th pillar pair holds a torch. 0 means no torches.
@export_range(0, 6) var torch_spacing: int = 1
@export_range(0, 24) var candle_groups: int = 4
@export var candle_energy: float = 1.1
## Candle wheels hanging over the middle of the hall.
@export_range(0, MAX_CHANDELIERS) var chandeliers: int = 0
## Mirrors the picture on wet surfaces. Costs speed.
@export var reflections: bool = false
@export var ambient_color: Color = Color.WHITE
@export var ambient_energy: float = 0.5
@export var fog_color: Color = Color.BLACK
@export var fog_density: float = 0.03
## Dust in the air that makes light beams visible.
@export var haze_density: float = 0.009
## Darkness in corners. 0 turns it off.
@export var corner_shadow: float = 1.2
## Mist lying on the floor. It is lit by the lamps around it.
@export var mist_color: Color = Color("8c8c8c")
@export_range(0.0, 2.0) var mist_density: float = 0.25
## Height in metres where the mist has thinned to a third.
@export_range(0.1, 4.0) var mist_height: float = 0.9
## Own light of the mist, so it shows in dark corners too.
@export_range(0.0, 1.0) var mist_glow: float = 0.04
@export var smoke_color: Color = Color("2a2420")
## The pale light falling in at the far end. Energy 0 means no such light.
@export var shaft_color: Color = Color.WHITE
@export var shaft_energy: float = 14.0


## Names every mistake in the data. Empty when the zone can be built.
func problems() -> Array[String]:
	var found: Array[String] = []
	var tones: Dictionary[String, Array] = {
		"wall": [wall, 4], "floor_tones": [floor_tones, 4], "trim": [trim, 4], "dirt": [dirt, 3],
		"growth": [growth, 3], "strands": [strands, 1], "leaves": [leaves, 1],
	}
	for key: String in tones:
		var colors: PackedColorArray = tones[key][0]
		var needed: int = tones[key][1]
		if colors.size() < needed:
			found.append("%s needs %d colors, has %d" % [key, needed, colors.size()])
	if carving.size() != CARVING_SIZE:
		found.append("carving needs %d rows, has %d" % [CARVING_SIZE, carving.size()])
	for i: int in carving.size():
		if carving[i].length() != CARVING_SIZE:
			found.append("carving row %d needs %d characters, has %d" % [i + 1, CARVING_SIZE, carving[i].length()])
	if features.has(null):
		found.append("features has an empty entry")
	if chandeliers < 0 or chandeliers > MAX_CHANDELIERS:
		found.append("chandeliers must be 0 to %d, is %d" % [MAX_CHANDELIERS, chandeliers])
	return found
