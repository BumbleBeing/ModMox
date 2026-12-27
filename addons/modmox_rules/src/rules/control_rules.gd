class_name ControlRules
extends RefCounted
## Layer 2, control (CR 613.1b, ADR 0109). Control is not a characteristic: each permanent
## keeps its controller on its Game Object, which the rest of the engine reads. A permanent is
## controlled by the player it entered the battlefield under (CR 110.2), who is its owner but
## for an effect that said "under your control". Control effects override that, the one with
## the latest timestamp winning (CR 613.7). MmGameState asks changes() right after each batch and
## performs what it returns as a batch of its own, so control is up to date before anything
## else happens, as ExileUntilRules's returns are.
# Later: control effects static abilities generate, once a card has one.


## The events that bring control up to date: each "for as long as you control [source]"
## effect whose controller no longer controls its source ends (CR 611.2b), then each permanent
## whose controller is not the one layer 2 now gives it changes controller, and leaves combat
## (CR 506.4).
static func changes(state: MmGameState) -> Array[MmEvent]:
	var events: Array[MmEvent] = []
	var given: Dictionary[int, int] = {}
	# continuous_effects is in the order they were created, so a later one overwrites.
	for active: ActiveContinuousEffect in state.continuous_effects:
		if not active.is_locked or active.effect.layer() != MmContinuousEffect.Layer.CONTROL:
			continue
		if active.duration == CreateContinuousEffect.Duration.FOR_AS_LONG_AS_YOU_CONTROL_SOURCE \
				and not controls_source(state, active.controller_id, active.source_object_id):
			events.append(ContinuousEffectEndedEvent.new(active.timestamp))
			continue
		for affected_id: int in active.affected_ids:
			given[affected_id] = active.controller_id
	for permanent: MmGameObject in state.battlefield.objects():
		var controller: int = given.get(permanent.id, permanent.default_controller_id)
		if controller == permanent.controller_id:
			continue
		events.append(ControlChangedEvent.new(permanent.id, controller))
		if state.combat.is_attacking(permanent.id) or state.combat.is_blocking(permanent.id):
			events.append(RemovedFromCombatEvent.new(permanent.id))
	return events


## Whether [param player_id] controls [param source_id] on the battlefield, as "for as long as
## you control [source]" asks. A source that left is a new object, never the same one.
static func controls_source(state: MmGameState, player_id: int, source_id: int) -> bool:
	var source: MmGameObject = state.object(source_id)
	return source != null and source.zone() == state.battlefield and source.controller_id == player_id
