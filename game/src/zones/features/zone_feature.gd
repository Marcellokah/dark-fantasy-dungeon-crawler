class_name ZoneFeature
extends Resource
## Something only some zones have. A zone lists its features in its data file.


## Adds the feature to the hall. Called after the walls, pillars and candles are laid out.
func build(_hall: ZoneHall) -> void:
	pass


## Whether the feature can fill a niche of a generated room.
func has_piece() -> bool:
	return false


## Fills one niche. Its back wall is where the left wall of the sample hall is, its middle is at z = 0,
## and it is 5 metres wide and 2 deep. index counts the niches of the room.
func build_piece(_niche: ZoneBuilder, _index: int) -> void:
	pass


## Fills the air of a generated room.
func build_air(_room: ZoneBuilder, _size: Vector3, _center: Vector3) -> void:
	pass
