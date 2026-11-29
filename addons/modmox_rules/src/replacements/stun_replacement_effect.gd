class_name StunReplacementEffect
extends MmReplacementEffect
## A stun counter's rule (CR 122.1d): "If a permanent with a stun counter on it would become
## untapped, instead remove a stun counter from it." No ability generates it: the game rules
## do, for each permanent with a stun counter, whenever it would be untapped, whether by its
## controller's untap step or by an effect (ADR 0107). One counter goes for each untap it
## replaces, so three keep a permanent tapped through three.


func applies_to(state: MmGameState, event: MmEvent, active: ActiveReplacementEffect) -> bool:
	var untapping: UntapEvent = event as UntapEvent
	if untapping == null or not active.is_locked_to(MmReference.to_object(untapping.object_id)):
		return false
	var permanent: MmGameObject = state.object(untapping.object_id)
	return permanent != null and permanent.counters_of(MmCounter.Kind.STUN) > 0


func replace(_state: MmGameState, event: MmEvent, _active: ActiveReplacementEffect) -> Array[MmEvent]:
	return [CountersRemovedEvent.new((event as UntapEvent).object_id, MmCounter.Kind.STUN, 1)]


func describe() -> String:
	return "a stun counter is removed instead"
