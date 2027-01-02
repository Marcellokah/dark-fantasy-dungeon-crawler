class_name GeneratedRoom
extends RefCounted
## Everything that is known about a fighting room before it is built.

var layout: RoomLayout
var encounter: Encounter
var placement: RoomPlacement
## How many floor plans were thrown away.
var failures: int = 0
## Whether this is the simple room that is used when nothing else works.
## It is an empty rectangle, but its shape is still the one that was planned.
var is_fallback: bool = false
