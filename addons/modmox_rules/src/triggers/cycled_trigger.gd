class_name CycledTrigger
extends MmTrigger
## "When you cycle this card" (CR 702.29c), as Deem Worthy says: "When you discard this card to
## pay a cycling cost" (engine ADR 0059's addendum). It matches a CardCycledEvent of its own
## card, which follows the discard, so it works from the graveyard the card went to
## (TriggeredAbility.is_triggered_from_graveyard, engine ADR 0094's addendum), and the card
## there is its source. "That player" is the player who cycled it.
# Later: "Whenever you cycle or discard a card" and "Whenever you cycle another card", once a
# card says so.


func matches(_state: MmGameState, event: MmEvent, context: MmEffectContext) -> bool:
	var cycled: CardCycledEvent = event as CardCycledEvent
	return cycled != null and cycled.card_object_id == context.source_object_id


func triggering_player_id(_state: MmGameState, event: MmEvent) -> int:
	return (event as CardCycledEvent).player_id


func triggering_object_id(event: MmEvent) -> int:
	return (event as CardCycledEvent).card_object_id
