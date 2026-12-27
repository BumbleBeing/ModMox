class_name CastDuringMainPhaseCondition
extends MmCondition
## "If you cast this spell during your main phase", as Tail Swipe says: true for a spell that
## was cast (MmGameObject.cast_from_zone_kind) while the game is in a main phase, precombat or
## postcombat (CR 505.1), of its controller's turn. It is asked as the spell resolves: a step
## never ends while the stack holds anything (CR 500.2), so a spell resolves in the step and
## turn it was cast in (engine ADR 0083's addendum). A copy of a spell was never cast
## (CR 707.10), so it is false for a copy, and false for anything but a spell.
## Later: "an opponent's main phase", and a permanent asking how the spell it was had been
## cast, once a card says so: whether it was cast at all is whether MmGameState.cast_spell_of()
## finds a spell for its source (engine ADR 0083's fifth addendum).


func is_true(state: MmGameState, context: MmEffectContext) -> bool:
	var spell: MmGameObject = state.object(context.source_object_id)
	if spell == null or spell.cast_from_zone_kind == MmGameObject.NOT_CAST:
		return false
	var main_phase: bool = state.step == MmTurn.Step.PRECOMBAT_MAIN or state.step == MmTurn.Step.POSTCOMBAT_MAIN
	return main_phase and MmTrigger.is_whose(MmTrigger.Whose.YOU, state.active_player_id, context)
