class_name HudScale
extends RefCounted
## The size of a HUD pixel in screen pixels. Always whole, so nothing is ever blurred.

## The HUD is drawn as if the screen had this many rows.
const ROWS: int = 180


@warning_ignore("integer_division")
static func pixel(screen_height: int) -> int:
	return maxi(1, screen_height / ROWS)


## Letters are finer than the stone.
@warning_ignore("integer_division")
static func font_pixel(screen_height: int) -> int:
	return maxi(1, pixel(screen_height) / 2)
