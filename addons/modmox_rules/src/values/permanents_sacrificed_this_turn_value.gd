class_name PermanentsSacrificedThisTurnValue
extends MmValue
## "The number of permanents [players] sacrificed this turn", as Sawblade Skinripper's "At
## the beginning of your end step, if you sacrificed one or more permanents this turn, this
## creature deals that much damage to any target." (engine ADR 0095's second addendum): added
## up over every player selected, from the count each keeps
## (MmPlayer.permanents_sacrificed_this_turn), which holds every permanent they sacrificed
## this turn, as a cost or by an effect, wherever a replacement effect sent it (CR 701.21a),
## and which a new turn clears.

@export var players: MmSelection


func evaluate(state: MmGameState, context: MmEffectContext) -> int:
	var total: int = 0
	for found: MmReference in players.select(state, context):
		if found.is_player():
			total += state.player(found.id).permanents_sacrificed_this_turn
	return total
