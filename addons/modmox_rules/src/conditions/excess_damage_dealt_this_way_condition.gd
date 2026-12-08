class_name ExcessDamageDealtThisWayCondition
extends MmCondition
## "Excess damage was dealt this way" (CR 120.10), as Orbital Plunge's "If excess damage was
## dealt this way, create a Lander token.": true once an earlier effect of the same spell or
## ability dealt a creature more damage than was lethal to it (DamageEvent.excess), which the
## spell or ability on the stack keeps (MmGameObject.excess_damage_dealt, engine ADR 0128). It
## is one question however many creatures were dealt excess damage. It reads only what the
## resolving spell or ability dealt, so it means nothing anywhere else.
# Later: "to that creature", excess damage dealt to one recipient alone, as Torch the
# Witness says, once a card with more than one recipient needs it.


func is_true(state: MmGameState, context: MmEffectContext) -> bool:
	var resolving: MmGameObject = state.object(context.own_object_id) if context.own_object_id != 0 else null
	return resolving != null and resolving.excess_damage_dealt > 0
