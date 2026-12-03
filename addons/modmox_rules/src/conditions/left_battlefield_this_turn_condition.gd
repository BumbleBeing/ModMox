class_name LeftBattlefieldThisTurnCondition
extends MmCondition
## "A [filter] left the battlefield [under whose control] this turn", as Renegade Rallier's
## revolt says: "if a permanent left the battlefield under your control this turn" (engine
## ADR 0095's fourth addendum). True while some permanent that left the battlefield this
## turn, for any zone, a token too, matches [member filter] and was controlled by
## [member whose], each seen as it last existed on the battlefield (CR 608.2h). Read from
## MmGameState.left_battlefield_this_turn(), which a new turn clears.

## What left, as it last existed. Null for any permanent.
@export var filter: MmFilter = null
## Whose control it left under, relative to the controller of the ability that asks: YOU is
## "under your control".
@export var whose: MmTrigger.Whose = MmTrigger.Whose.ANY


func is_true(state: MmGameState, context: MmEffectContext) -> bool:
	for object_id: int in state.left_battlefield_this_turn():
		var seen: MmGameObject = state.object_or_last_known(object_id)
		if seen == null or not MmTrigger.is_whose(whose, seen.controller_id, context):
			continue
		if filter == null or filter.matches(state, MmReference.to_object(object_id), context):
			return true
	return false
