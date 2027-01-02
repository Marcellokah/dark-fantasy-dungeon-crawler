class_name SoundSet
extends Resource
## The variants of one sound, such as a footstep, and how it is played.

@export var variants: Array[AudioStream] = []
@export_range(-60.0, 12.0, 0.5) var volume_db: float = 0.0
## The pitch moves at most this much up or down.
@export_range(0.0, 0.5, 0.01) var pitch_spread: float = 0.05
@export_group("In the world")
## Metres. Farther away it cannot be heard at all.
@export_range(1.0, 100.0, 0.5) var max_distance: float = 20.0
## Metres. Within this distance it does not get much louder.
@export_range(0.1, 50.0, 0.1) var unit_size: float = 4.0
