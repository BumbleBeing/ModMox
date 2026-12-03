class_name DiscardHandCost
extends MmCost
## "Discard your hand" as a cost (CR 701.9a, 118), as Reverberating Summons's "{1}{R},
## Discard your hand, Sacrifice this enchantment: Draw two cards." (engine ADR 0088's
## sixth addendum): every card of the payer's hand goes to their graveyard all at once, with
## nothing to choose. It is always payable, an empty hand too, as Lion's Eye Diamond's ruling
## says, since discarding a hand of no cards is still discarding it. It needs nothing of its
## source, so it can be paid after the source has left. As part of an activated ability's
## cost, CastProcedure pays it with the ability's other costs that ask nothing, once the mana
## is paid (CR 601.2h).


func can_pay(_state: MmGameState, _source: MmGameObject, _payer_id: int) -> bool:
	return true


## Discards every card of the payer's hand as one batch (ADR 0017).
func pay(state: MmGameState, _source: MmGameObject, payer_id: int, _chosen: Array[int]) -> void:
	var payer: MmPlayer = state.player(payer_id)
	var moves: Array[MmEvent] = []
	for id: int in payer.hand.object_ids():
		moves.append(ZoneChangeEvent.new(state.object(id), payer.graveyard, MmZone.BOTTOM, ZoneChangeEvent.Reason.DISCARD))
	if not moves.is_empty():
		state.perform_together(moves)
