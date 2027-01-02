class_name CampfireParty
extends Node3D
## Seats the players around the fire. Co-op only has to call set_players() with a longer list.

const MAX_PLAYERS: int = 2

var _seats: Array[CampfireSeat] = []


func _ready() -> void:
	for child: Node in get_children():
		if child is CampfireSeat:
			_seats.append(child)


func set_players(players: PackedStringArray) -> void:
	if players.size() > MAX_PLAYERS:
		push_warning("Only %d of %d players fit around the fire" % [MAX_PLAYERS, players.size()])
	for i: int in _seats.size():
		_seats[i].occupied = i < players.size()


func character_count() -> int:
	return _seats.filter(func(seat: CampfireSeat) -> bool: return seat.character.visible).size()


func empty_seat_count() -> int:
	return _seats.filter(func(seat: CampfireSeat) -> bool: return seat.waiting_sword.visible).size()
