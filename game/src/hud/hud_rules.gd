class_name HudRules
extends Resource
## The tunable numbers of the HUD. Lengths are in HUD pixels, times in seconds.

@export_group("Bars")
## The bars of the player grow with the maximum: this much for one health or stamina.
@export_range(0.05, 5.0, 0.05) var pixels_per_point: float = 0.75
@export_range(1, 300) var longest_bar: int = 150
@export_range(1, 300) var enemy_bar_length: int = 30
## How long the lost part stays fully yellow, then how long it takes to disappear.
@export_range(0.0, 5.0, 0.05) var loss_hold_time: float = 0.7
@export_range(0.01, 5.0, 0.05) var loss_fade_time: float = 0.3

@export_group("Fading")
## Everything has to be back within 0.1 seconds. A bit less, so that it also holds between two frames.
@export_range(0.01, 1.0, 0.01) var fade_in_time: float = 0.08
@export_range(0.01, 5.0, 0.05) var fade_out_time: float = 0.5
## How long the HUD stays after the last thing that needed it.
@export_range(0.0, 30.0, 0.1) var calm_time: float = 4.0
## At or below this share of the maximum the health bar never fades out.
@export_range(0.0, 1.0, 0.01) var low_health_share: float = 0.3
## How long the bar of an enemy stays after the player hurt it, and after it died.
@export_range(0.0, 30.0, 0.1) var enemy_hurt_time: float = 5.0
@export_range(0.0, 30.0, 0.1) var enemy_dead_time: float = 1.0


## The length of a bar of the player.
func bar_length(maximum: float) -> int:
	return clampi(roundi(maximum * pixels_per_point), 1, longest_bar)


## How much of a bar is filled. Anything above zero shows at least one pixel.
static func filled(value: float, maximum: float, length: int) -> int:
	if value <= 0.0 or maximum <= 0.0:
		return 0
	return clampi(roundi(value / maximum * length), 1, length)
