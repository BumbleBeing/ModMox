class_name CastAnotherSpellThisTurnCondition
extends MmCondition
## "If you've cast another spell this turn", as Sage of the Skies's intervening "if" says
## (CR 603.4): true while the controller has cast a spell this turn besides the ability's
## source. Read from the spells the game state keeps as each became cast (CR 601.2i,
## MmGameState.spells_cast_this_turn()), so a source that is a spell they cast, still on the
## stack, is not counted. A copy of a spell was never cast (CR 707.10), so it is never among
## them. With [member filter] it is "If you've cast another [filter] spell this turn", as Mage
## Duel's "another instant or sorcery spell" (engine ADR 0050's fourth addendum): only a
## spell that matched it as it was cast counts, though it has left the stack since.
## Later: a permanent cast this turn with this condition would count the spell it was, once a
## card puts it on a permanent's ability; it would leave out the spell
## MmGameState.cast_spell_of() finds for its source as well (engine ADR 0083's fifth addendum).

## What the other spell must be, such as an instant or sorcery; null for any spell.
@export var filter: MmFilter = null


func is_true(state: MmGameState, context: MmEffectContext) -> bool:
	for spell: MmGameObject in state.spells_cast_this_turn():
		if spell.controller_id != context.controller_id or spell.id == context.source_object_id:
			continue
		if filter == null or filter.matches(state, MmReference.to_object(spell.id), context):
			return true
	return false
