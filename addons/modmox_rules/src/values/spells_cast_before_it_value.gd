class_name SpellsCastBeforeItValue
extends MmValue
## "Each other spell that was cast before it this turn", as storm counts (CR 702.40a): the
## spells cast this turn, by either player, before the source, a spell itself, became cast,
## from the record kept of every spell as it became cast (MmGameState.spells_cast_this_turn()),
## so a spell countered or resolved since is counted, and a copy, which is not cast
## (CR 707.10), never is. 0 for a source cast by no one this turn.


func evaluate(state: MmGameState, context: MmEffectContext) -> int:
	var before: int = 0
	for spell: MmGameObject in state.spells_cast_this_turn():
		if spell.id == context.source_object_id:
			return before
		before += 1
	return 0
