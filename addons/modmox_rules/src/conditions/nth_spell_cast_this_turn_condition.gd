class_name NthSpellCastThisTurnCondition
extends MmCondition
## "If it was the [nth] spell you cast this turn", as Codespell Cleric's intervening "if" says
## (CR 603.4): true while its source is a spell the context's controller cast this turn as
## their [member nth] spell, or the permanent such a spell became (CR 608.3), still on the
## battlefield or as it last existed (engine ADR 0083's fifth addendum). Its place is read
## from the spells kept as each became cast (CR 601.2i, MmGameState.cast_spell_of()), so it is
## fixed then: spells cast in response come after it, and the other player's spells are never
## counted. A permanent that was never cast, as one put onto the battlefield or the token a
## copy of a spell becomes (CR 707.10), was no spell anyone cast, so it is false for it.

## Which spell: 1 for the first, 2 for the second.
@export var nth: int = 1


func is_true(state: MmGameState, context: MmEffectContext) -> bool:
	var spell: MmGameObject = state.cast_spell_of(context.source_object_id)
	if spell == null or spell.controller_id != context.controller_id:
		return false
	var place: int = 0
	for cast: MmGameObject in state.spells_cast_this_turn():
		if cast.controller_id != context.controller_id:
			continue
		place += 1
		if cast.id == spell.id:
			return place == nth
	return false
