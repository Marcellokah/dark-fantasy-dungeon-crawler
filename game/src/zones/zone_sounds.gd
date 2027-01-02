class_name ZoneSounds
extends Resource
## What a zone sounds like when nobody moves: its air, far away sounds, torches and echo.
## The far sounds must never be steps, bones or weapons. Those always mean a real enemy.

## Sounds everywhere without a break.
@export var air: SoundSet
## At every torch.
@export var torch: SoundSet
## Single sounds from far away, and how often each comes compared with the others.
@export var distant: Dictionary[SoundSet, float] = {}
@export_range(0.0, 600.0, 0.5, "suffix:s") var min_wait: float = 8.0
@export_range(0.0, 600.0, 0.5, "suffix:s") var max_wait: float = 20.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var min_distance: float = 10.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var max_distance: float = 25.0
## The room answers every effect with this, null means no echo.
@export var echo: AudioEffectReverb
