class_name EntersAsCopyAbility
extends StaticAbility
## "You may have this enchantment enter as a copy of any artifact or enchantment on the
## battlefield.", as Mirrormade says (CR 707.5, 614.1c): a static ability that does nothing on
## the battlefield. As its permanent spell resolves, before it enters, its controller is asked
## whether it enters as a copy and, on yes, which permanent matching [member filter] it copies
## (engine ADR 0052's second addendum). It then arrives already a copy, through a copy effect
## (layer 1) fixing the copiable values that permanent had then, so the copied permanent's
## "enters" abilities trigger, and this ability, no copiable value of what it copies, is gone.
## With nothing to copy, nothing is asked.
## Later: an Aura to copy, which is attached to something chosen as it enters (CR 303.4f);
## an "as this enters" choice of what it copies, such as a creature type; and other ways onto
## the battlefield asking it, once a card needs each.

## What it may copy, such as "artifact or enchantment".
@export var filter: MmFilter


func describe() -> String:
	return "you may have this permanent enter as a copy"


## What a permanent spell [param entering_id] that [param controller_id] controls may enter as
## a copy of: each permanent matching [member filter], in ID order, but an Aura.
func candidates(state: MmGameState, controller_id: int, entering_id: int) -> Array[MmReference]:
	var found: Array[MmReference] = []
	var context: MmEffectContext = MmEffectContext.new(controller_id, entering_id)
	for permanent: MmGameObject in MmGameObject.sort_by_id(state.battlefield.objects()):
		var candidate: MmReference = MmReference.to_object(permanent.id)
		if state.characteristics_of(permanent).has_subtype("Aura"):
			continue
		if filter == null or filter.matches(state, candidate, context):
			found.append(candidate)
	return found
