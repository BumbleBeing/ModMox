class_name AttachedThisWayCondition
extends MmCondition
## "One or more [filter] become attached to [to] this way" (CR 603.12, 701.3), as the
## reflexive trigger of Thorin, Mountain-king's ability says: "When one or more Equipment
## become attached to that creature this way, ...". True once an earlier effect of the same
## spell or ability attached at least one permanent matching [member filter] to the one
## permanent [member to] finds (MmEffectContext.attached_ids, engine ADR 0088's eighth
## addendum). An Equipment already attached to it does not become attached (CR 701.3b), nor
## does one that was an illegal target as the ability resolved (CR 608.2b), so neither
## counts; one taken from another creature does (CR 701.3a). It reads only what the
## resolving spell or ability did, so it means nothing anywhere else.

## What became attached, "Equipment". Null for any permanent.
@export var filter: MmFilter
## What they became attached to, "that creature".
@export var to: MmSelection


func is_true(state: MmGameState, context: MmEffectContext) -> bool:
	var found_to: Array[MmGameObject] = to.select_permanents(state, context)
	if found_to.size() != 1:
		return false
	for id: int in context.attached_ids:
		var attached: MmGameObject = state.object(id)
		if attached != null and attached.attached_to_object_id == found_to[0].id \
				and (filter == null or filter.matches(state, MmReference.to_object(id), context)):
			return true
	return false
