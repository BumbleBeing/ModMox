class_name ControlChangedEvent
extends MmEvent
## A permanent comes under another player's control, as layer 2 now says it is (CR 613.1b,
## ADR 0109). Its new controller has not controlled it since their most recent turn began, so
## it is summoning sick for them (CR 302.6).

var object_id: int
var controller_id: int


func _init(permanent_id: int, new_controller_id: int) -> void:
	object_id = permanent_id
	controller_id = new_controller_id


func apply(state: MmGameState) -> void:
	state.object(object_id).change_controller(controller_id, state.game_turn)


func describe() -> String:
	return "CONTROL CHANGED: object %d to player %d" % [object_id, controller_id]
