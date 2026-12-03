class_name ExtraTurnAddedEvent
extends MmEvent
## A player is given an extra turn, added directly after this one (CR 500.7).

var player_id: int


func _init(taking_player_id: int) -> void:
	player_id = taking_player_id


func apply(state: MmGameState) -> void:
	state.add_extra_turn(player_id)


func describe() -> String:
	return "EXTRA TURN ADDED: player %d takes an extra turn after this one" % player_id
