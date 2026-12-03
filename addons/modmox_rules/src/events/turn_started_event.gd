class_name TurnStartedEvent
extends MmEvent
## A new turn begins for [member active_player_id] (CR 500.1), an extra turn when
## [member is_extra_turn] (CR 500.7).

var active_player_id: int
var is_extra_turn: bool
## The Game Turn and the active player's own Turn Number, set when the event is applied.
var game_turn: int = 0
var turn_number: int = 0


func _init(new_active_player_id: int, is_extra: bool) -> void:
	active_player_id = new_active_player_id
	is_extra_turn = is_extra


func apply(state: MmGameState) -> void:
	state.game_turn += 1
	state.active_player_id = active_player_id
	if is_extra_turn:
		state.take_extra_turn()
	for each_player: MmPlayer in state.players:
		each_player.reset_turn_counters()
	state.clear_ability_resolutions()  # ADR 0056: "this turn".
	state.clear_deaths()  # ADR 0095: "this turn".
	state.clear_spells_cast()  # Engine ADR 0050's fourth addendum: "this turn".
	var active: MmPlayer = state.player(active_player_id)
	active.begin_turn(state.game_turn)
	game_turn = state.game_turn
	turn_number = active.turn_number
	# Engine ADR 0100's addendum: "until the end of your next turn" is this turn now, an extra
	# turn or not.
	for card: MmGameObject in state.exile.objects():
		if card.playable_by_player_id == active_player_id \
				and card.playable_through_game_turn == MmGameObject.THROUGH_NEXT_TURN:
			card.permit_playing(active_player_id, game_turn)


func describe() -> String:
	return "TURN STARTED: game turn %d, player %d turn %d%s" % [game_turn, active_player_id, turn_number,
		" (extra)" if is_extra_turn else ""]
