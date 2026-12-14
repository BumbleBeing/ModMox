class_name ExileFromGraveyardCost
extends MmCost
## "Exile a [filter] card from your graveyard" (CR 701.13a), as Kishla Trawlers's "you may
## exile a creature card from your graveyard": the payer chooses one card of their own
## graveyard matching [member filter] as it is paid, and it is exiled. Payable only while
## their graveyard holds [member count] of them. The choice is a ChooseObjectDecision whose
## purpose is EXILE_FROM_GRAVEYARD. The filter is authored without "from your graveyard",
## which the cost says, and a null one is any card. It needs nothing of its source, so it can
## be paid after the source has left. With [member count] it is "Exile three cards from your
## graveyard", as Kessig Wolfrider's: CastProcedure asks the choice once for each card and
## exiles each as it is chosen (CR 601.2h, engine ADR 0088's second addendum). With
## [member is_other] it is "Exile two other cards from your graveyard", as Satyr's Cunning's
## escape cost: its source is never one of them (engine ADR 0131).
# Later: more than one card in a cost paid as an effect resolves, once a card says so.

@export var filter: MmFilter
## How many cards are exiled.
@export var count: int = 1
## "Other cards": the source is never one of them. A spell is on the stack by the time its
## cost is paid (CR 601.2a), so for a cast from the graveyard this matters to whether the cast
## is offered, asked while the card is still there.
@export var is_other: bool = false


func can_pay(state: MmGameState, source: MmGameObject, payer_id: int) -> bool:
	return candidates(state, source, payer_id).size() >= count


## Asks which card to exile, one of [member count]. Its stack object is the source's ID here; a resolution asking
## it names the ability resolving instead.
func choice(state: MmGameState, source: MmGameObject, payer_id: int) -> MmPendingDecision:
	var decision: ChooseObjectDecision = ChooseObjectDecision.new(payer_id, 0 if source == null else source.id,
		ChooseObjectDecision.NO_CHOICE_INDEX, filter, candidates(state, source, payer_id))
	decision.purpose = ChooseObjectDecision.Purpose.EXILE_FROM_GRAVEYARD
	return decision


## Exiles the chosen card, one of [member count].
func pay(state: MmGameState, _source: MmGameObject, _payer_id: int, chosen: Array[int]) -> void:
	assert(chosen.size() == 1, "Exile exactly one card, not %d." % chosen.size())
	state.perform(ZoneChangeEvent.new(state.object(chosen[0]), state.exile, MmZone.BOTTOM, ZoneChangeEvent.Reason.EXILE))


## The cards of the payer's graveyard that may be exiled for it, in their zone's order.
func candidates(state: MmGameState, source: MmGameObject, payer_id: int) -> Array[MmReference]:
	var context: MmEffectContext = MmEffectContext.new(payer_id, 0 if source == null else source.id)
	var found: Array[MmReference] = []
	for card: MmGameObject in state.player(payer_id).graveyard.objects():
		if is_other and source != null and card.id == source.id:
			continue
		var reference: MmReference = MmReference.to_object(card.id)
		if filter == null or filter.matches(state, reference, context):
			found.append(reference)
	return found
