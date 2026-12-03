class_name TakeExtraTurnEffect
extends MmEffect
## "[players] take(s) an extra turn after this one" (CR 500.7), as Time Walk's "Take an extra
## turn after this one.": each selected player is given a turn added directly after this
## one. Several players' are added one at a time in APNAP order, and the turn added last is
## taken first, so the other player's extra turn comes before the active player's.

@export var players: MmSelection


func next_batch(state: MmGameState, context: MmEffectContext, step: int, _numbers: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	if step > 0:
		return events
	var selected: Array[int] = []
	for player: MmReference in players.select(state, context):
		if player.is_player():
			selected.append(player.id)
	# CR 500.7 and CR 101.4: added one at a time, the active player's first.
	var active_id: int = state.active_player_id
	for player_id: int in [active_id, state.opponent_of(active_id).id]:
		if selected.has(player_id):
			events.append(ExtraTurnAddedEvent.new(player_id))
	return events


func selections() -> Array[MmSelection]:
	return [players]
