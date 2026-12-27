class_name AdditionalCostPaidCondition
extends MmCondition
## "If this spell's additional cost was paid", as Voltage Surge says, or "If it was kicked"
## (CR 702.33d), as Cinderclasm does (engine ADR 0086's third addendum): true while the spell
## whose context asks, the context's source, was cast paying its optional additional cost
## (MmGameObject.paid_optional_additional_cost), or has an additional cost that is not
## optional, which every cast pays. A copy of a spell has the choices it was cast with
## (CR 707.10), so it is true for a copy of one that was paid for. False for anything but a
## spell.
## Later: a permanent asking whether the spell it was had been kicked, as "When this creature
## enters, if it was kicked", once a card says so: it would read the spell
## MmGameState.cast_spell_of() finds for its source (engine ADR 0083's fifth addendum).


func is_true(state: MmGameState, context: MmEffectContext) -> bool:
	var spell: MmGameObject = state.object(context.source_object_id)
	if spell == null or spell.zone() == null or spell.zone().kind != MmZone.Kind.STACK:
		return false
	if spell.paid_optional_additional_cost:
		return true
	for ability: MmAbility in state.characteristics_of(spell).abilities:
		var additional: AdditionalCostAbility = ability as AdditionalCostAbility
		if additional != null and not additional.is_optional:
			return true
	return false
