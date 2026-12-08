class_name PreventDamageReplacementEffect
extends MmReplacementEffect
## Prevents damage (CR 615): all of it, or as much as a shield has left (CR 615.7). Prevented
## damage is never dealt (CR 615.1), so nothing that reacts to damage sees it, and the
## prevention is recorded as a DamagePreventedEvent instead.

## Only damage from sources this matches is prevented; null means any source, as for Fog.
@export var sources: MmFilter = null
## For an effect not locked to particular players or objects: only damage to recipients this
## matches, checked when the damage would be dealt. Null means any recipient.
@export var recipients: MmFilter = null
## Only combat damage, as for Fog (CR 510.2).
@export var combat_only: bool = false
## Prevents damage dealt by what it covers as well as damage dealt to it: "dealt to and dealt
## by target creature" (ADR 0019's addendum).
@export var prevents_damage_they_deal: bool = false


func applies_to(state: MmGameState, event: MmEvent, active: ActiveReplacementEffect) -> bool:
	var damage: DamageEvent = event as DamageEvent
	if damage == null or damage.amount <= 0 or active.remaining == 0:
		return false
	if combat_only and not damage.is_combat:
		return false
	var context: MmEffectContext = MmEffectContext.new(active.controller_id, active.source_object_id)
	var dealer: MmReference = MmReference.to_object(damage.source_object_id)
	if not _covers(state, damage.recipient, active, context) \
			and not (prevents_damage_they_deal and _covers(state, dealer, active, context)):
		return false
	return sources == null or sources.matches(state, dealer, context)


func replace(_state: MmGameState, event: MmEvent, active: ActiveReplacementEffect) -> Array[MmEvent]:
	var damage: DamageEvent = event as DamageEvent
	var prevented: int = damage.amount
	var shield_timestamp: int = 0
	if active.remaining != ActiveReplacementEffect.UNLIMITED:
		prevented = mini(damage.amount, active.remaining)
		shield_timestamp = active.timestamp
	var events: Array[MmEvent] = [DamagePreventedEvent.new(damage.source_object_id, damage.recipient, prevented,
		damage.is_combat, active.source_card_id, shield_timestamp)]
	if prevented < damage.amount:
		# CR 615.7: a shield prevents only as much as it has left; the rest is still dealt, by the
		# same spell or ability (engine ADR 0128).
		var rest: DamageEvent = damage.copy()
		rest.amount = damage.amount - prevented
		events.append(rest)
	return events


func prevents_everything(active: ActiveReplacementEffect) -> bool:
	return active.remaining == ActiveReplacementEffect.UNLIMITED


func describe() -> String:
	return "prevent %sdamage%s" % ["combat " if combat_only else "", " to and by" if prevents_damage_they_deal else ""]


## Whether [param reference] is one [param active] is about: one it was locked to, or, for
## an effect locked to none, one its recipients Filter matches, or any without one.
func _covers(state: MmGameState, reference: MmReference, active: ActiveReplacementEffect, context: MmEffectContext) -> bool:
	if active.affected.is_empty():
		return recipients == null or recipients.matches(state, reference, context)
	return active.is_locked_to(reference)
