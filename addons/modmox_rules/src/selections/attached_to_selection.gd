class_name AttachedToSelection
extends MmSelection
## "Equipped creature": the permanent this ability's source is attached to (CR 301.5).
## Selects nothing while the source is attached to nothing, or to something that has left
## the battlefield.
## With [member is_as_it_last_existed] it is what the source was attached to as each last
## existed, as Tezzeret's Touch's "When enchanted artifact is put into a graveyard" asks
## (CR 603.10a, engine ADR 0041's addendum): found once it has left the battlefield, and
## even when the source left with it.

## True to look at the source and what it was attached to as they last existed.
@export var is_as_it_last_existed: bool = false


func select(state: MmGameState, context: MmEffectContext) -> Array[MmReference]:
	var source: MmGameObject = state.object_or_last_known(context.source_object_id) if is_as_it_last_existed \
		else state.object(context.source_object_id)
	if source == null or source.attached_to_object_id == 0:
		return []
	if is_as_it_last_existed:
		var was_attached_to: MmGameObject = state.object_or_last_known(source.attached_to_object_id)
		if was_attached_to == null:
			return []
		return [MmReference.to_object(was_attached_to.id)]
	var attached_to: MmGameObject = state.object(source.attached_to_object_id)
	if attached_to == null or attached_to.zone() != state.battlefield:
		return []
	return [MmReference.to_object(attached_to.id)]
