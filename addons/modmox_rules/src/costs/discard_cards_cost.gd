class_name DiscardCardsCost
extends MmCost
## "Discard [count] cards" as a cost (CR 701.9a, 118), as Irreverent Gremlin's "you may
## discard a card. If you do, draw a card.": the payer chooses that many cards of their own
## hand as it is paid, and they go to their graveyard all at once. Payable only while their
## hand holds [member count] cards, so "if you do" never happens with an empty hand
## (CR 118.3). The choice is the ChooseCardsToDiscardDecision a DiscardEffect asks, asked only
## when there is a choice: a hand of exactly that many cards is discarded whole. It needs
## nothing of its source, so it can be paid after the source has left. As part of an
## activated ability's cost, as a Blood token's "{1}, {T}, Discard a card, Sacrifice this
## token: Draw a card." (CR 111.10g), CastProcedure asks it with the ability's other costs,
## before the mana (CR 601.2h). With a [member filter] it is "Discard [count] [filter] cards",
## as Pack Guardian's "you may discard a land card. If you do, create a 2/2 green Wolf creature
## token.": only the cards of the hand that match are counted, offered and discarded, so a hand
## holding exactly that many of them discards them unasked, whatever else it holds.

## How many cards are discarded.
@export var count: int = 1
## Which cards of the hand may be discarded, "a land card"; null is any card. "Your hand" is
## part of the words, so the filter leaves it out.
@export var filter: MmFilter = null


func can_pay(state: MmGameState, source: MmGameObject, payer_id: int) -> bool:
	return discardable(state, source, payer_id).size() >= count


## Asks which cards to discard, or null when the hand holds just that many that may be.
func choice(state: MmGameState, source: MmGameObject, payer_id: int) -> MmPendingDecision:
	var cards: Array[int] = discardable(state, source, payer_id)
	if cards.size() <= count:
		return null
	return ChooseCardsToDiscardDecision.new(payer_id, count, cards)


## Discards the chosen cards, or every card that may be discarded when nothing was chosen.
func pay(state: MmGameState, source: MmGameObject, payer_id: int, chosen: Array[int]) -> void:
	var payer: MmPlayer = state.player(payer_id)
	var discarded: Array[int] = chosen if not chosen.is_empty() else discardable(state, source, payer_id)
	var moves: Array[MmEvent] = []
	for id: int in discarded:
		moves.append(ZoneChangeEvent.new(state.object(id), payer.graveyard, MmZone.BOTTOM, ZoneChangeEvent.Reason.DISCARD))
	state.perform_together(moves)


## The cards of the payer's hand that may be discarded for it, in their zone's order.
func discardable(state: MmGameState, source: MmGameObject, payer_id: int) -> Array[int]:
	var hand: Array[int] = state.player(payer_id).hand.object_ids()
	if filter == null:
		return hand
	var context: MmEffectContext = MmEffectContext.new(payer_id, 0 if source == null else source.id)
	var found: Array[int] = []
	for id: int in hand:
		if filter.matches(state, MmReference.to_object(id), context):
			found.append(id)
	return found
