class_name DiedThisTurnValue
extends MmValue
## "The number of creatures that died under [whose] control this turn", as Callous
## Sell-Sword's "This creature enters with a +1/+1 counter on it for each creature that died
## under your control this turn" (CR 700.4, engine ADR 0095's fifth addendum): counted from
## what was put into a graveyard from the battlefield this turn
## (MmGameState.died_this_turn()), each a creature seen as it last existed there, a token
## too. One a replacement exiled instead never died. A new turn clears the record.

## Which creatures count, as they last existed. Null for any creature.
@export var filter: MmFilter = null
## Whose control it died under, relative to the controller of the ability that asks: YOU is
## "under your control".
@export var whose: MmTrigger.Whose = MmTrigger.Whose.YOU


func evaluate(state: MmGameState, context: MmEffectContext) -> int:
	var count: int = 0
	for object_id: int in state.died_this_turn():
		var died: MmGameObject = state.object_or_last_known(object_id)
		if died == null or not MmTrigger.is_whose(whose, died.controller_id, context):
			continue
		if not state.characteristics_of(died).has_card_type(MmCardTypes.CardType.CREATURE):
			continue
		if filter == null or filter.matches(state, MmReference.to_object(object_id), context):
			count += 1
	return count
