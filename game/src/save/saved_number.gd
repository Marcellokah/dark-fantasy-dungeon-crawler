class_name SavedNumber
extends RefCounted
## Reads whole numbers back from a save. JSON turns every number into a float.

## Larger JSON numbers are no longer exact.
const MAXIMUM: int = 9007199254740992


## The value as a whole number from 0 to MAXIMUM, or -1 for anything else.
static func whole(value: Variant) -> int:
	if value is int:
		return value if value >= 0 and value <= MAXIMUM else -1
	if value is float and value >= 0.0 and value <= float(MAXIMUM) and value == floorf(value):
		return int(value)
	return -1
