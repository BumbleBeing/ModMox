class_name ReturnedThisWayCondition
extends MmCondition
## "A permanent was returned this way" (CR 608.2c), as Nurturing Pixie's "return up to one
## target non-Faerie, nonland permanent you control to its owner's hand. If a permanent was
## returned this way, put a +1/+1 counter on this creature.": true once an earlier
## ReturnToHandEffect of the same spell or ability returned something, which it remembers
## among the cards it moved (MmEffectContext.moved_ids, engine ADR 0080's sixth addendum). It
## asks whether one of them is in a hand now, since the context remembers what any earlier
## effect moved, such as the cards milled, and only a returned card is put into a hand. A
## token returned is still in the hand until state-based actions, so it counts; a spell cast
## with flashback is exiled instead, so it does not. It reads only what the resolving spell
## or ability did, so it means nothing anywhere else.
# Later: "If a card was returned this way", a return from a graveyard, once a card says so:
# its words would need where the card was returned from.


func is_true(state: MmGameState, context: MmEffectContext) -> bool:
	for id: int in context.moved_ids:
		var moved: MmGameObject = state.object(id)
		if moved != null and moved.zone() != null and moved.zone().kind == MmZone.Kind.HAND:
			return true
	return false
