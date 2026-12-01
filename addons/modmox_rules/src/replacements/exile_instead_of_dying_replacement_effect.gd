class_name ExileInsteadOfDyingReplacementEffect
extends MmReplacementEffect
## What ExileInsteadOfDyingEffect creates for the turn: a creature that would die, put into
## a graveyard from the battlefield (CR 700.4) by any means (destruction, sacrifice, 0
## toughness, the legend rule), is put into its owner's exile instead (CR 614.1a). The move
## keeps its reason, so it is still a destruction that regeneration may replace, but it is
## no longer a death: nothing "dies" triggers and the creature is not counted as having died
## this turn. Once it is headed for exile it no longer matches, so two of these never apply
## to one move.

## For an effect not locked to particular permanents: only creatures this matches, checked
## when the creature would die (CR 611.2c). Null means any creature.
@export var filter: MmFilter = null


func applies_to(state: MmGameState, event: MmEvent, active: ActiveReplacementEffect) -> bool:
	var dying: ZoneChangeEvent = event as ZoneChangeEvent
	if dying == null or dying.from_zone_kind != MmZone.Kind.BATTLEFIELD or dying.to_zone_kind != MmZone.Kind.GRAVEYARD:
		return false
	var permanent: MmGameObject = state.object(dying.object_id)
	if permanent == null or not state.characteristics_of(permanent).has_card_type(MmCardTypes.CardType.CREATURE):
		return false  # CR 700.4: only a creature dies.
	var reference: MmReference = MmReference.to_object(dying.object_id)
	if not active.affected.is_empty():
		return active.is_locked_to(reference)
	var context: MmEffectContext = MmEffectContext.new(active.controller_id, active.source_object_id)
	return filter == null or filter.matches(state, reference, context)


func replace(state: MmGameState, event: MmEvent, _active: ActiveReplacementEffect) -> Array[MmEvent]:
	var exiled: ZoneChangeEvent = (event as ZoneChangeEvent).copy(state)
	exiled.to_zone_kind = state.exile.kind
	exiled.to_owner_id = state.exile.owner_id
	return [exiled]


func describe() -> String:
	return "exile instead of dying"
