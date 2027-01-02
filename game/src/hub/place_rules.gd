class_name PlaceRules
extends Resource
## When a place of the Hub can be used.

## From the middle of the place, whatever the height.
@export_range(0.1, 10.0, 0.1, "suffix:m") var reach: float = 2.0
