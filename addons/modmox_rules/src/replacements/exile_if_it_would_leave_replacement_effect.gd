class_name ExileIfItWouldLeaveReplacementEffect
extends MmReplacementEffect
## What ExileIfItWouldLeaveEffect creates: the permanent it is locked to, about to leave the
## battlefield for anywhere but exile by any means (destruction, sacrifice, 0 toughness, a
## return to a hand or library), is put into its owner's exile instead (CR 614.1a), as
## unearth says (CR 702.84a). The move keeps its reason, so it is still a destruction that
## regeneration may replace, but a creature exiled so never dies. Once the permanent is headed
## for exile it no longer matches, so it never applies twice to one move. Once the permanent
## has left it is a new object (ADR 0008), which this never applies to.


func applies_to(_state: MmGameState, event: MmEvent, active: ActiveReplacementEffect) -> bool:
	var leaving: ZoneChangeEvent = event as ZoneChangeEvent
	if leaving == null or leaving.from_zone_kind != MmZone.Kind.BATTLEFIELD or leaving.to_zone_kind == MmZone.Kind.EXILE:
		return false
	return active.is_locked_to(MmReference.to_object(leaving.object_id))


func replace(state: MmGameState, event: MmEvent, _active: ActiveReplacementEffect) -> Array[MmEvent]:
	var exiled: ZoneChangeEvent = (event as ZoneChangeEvent).copy(state)
	exiled.to_zone_kind = state.exile.kind
	exiled.to_owner_id = state.exile.owner_id
	return [exiled]


func describe() -> String:
	return "exile instead of leaving the battlefield"
