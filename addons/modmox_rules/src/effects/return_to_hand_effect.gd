class_name ReturnToHandEffect
extends MmEffect
## "Return [selection] to its owner's hand": each selected card in a graveyard, each
## selected permanent and each selected spell is put into its owner's hand, all at once. A
## permanent becomes a new object there, with none of its counters or damage (ADR 0008).
## A spell is not countered, so "can't be countered" doesn't stop it (ADR 0014's seventh
## addendum): a copy of a spell ceases to exist in the hand (CR 707.10a, 704.5e), and a spell
## cast with flashback is exiled instead (CR 702.34a). An ability on the stack is never
## returned. It remembers what it returned, for a later "If a permanent was returned this way"
## (ReturnedThisWayCondition, engine ADR 0080's sixth addendum).

@export var selection: MmSelection


func next_batch(state: MmGameState, context: MmEffectContext, step: int, _numbers: Array[int]) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	if step > 0:
		return events
	for card: MmGameObject in selection.select_objects(state, context):
		if card.zone() == null:
			continue
		var to_zone: MmZone = state.player(card.owner_id).hand
		match card.zone().kind:
			MmZone.Kind.GRAVEYARD, MmZone.Kind.BATTLEFIELD:
				pass
			MmZone.Kind.STACK:
				if not card.is_card_or_copy():
					continue
				if card.cast_with_flashback:
					to_zone = state.exile
			_:
				continue
		events.append(ZoneChangeEvent.new(card, to_zone, MmZone.BOTTOM, ZoneChangeEvent.Reason.RETURN_TO_HAND))
	return events


func remembers_moved_cards() -> bool:
	return true


func selections() -> Array[MmSelection]:
	return [selection]
