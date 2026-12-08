class_name DamageIncreaseReplacementEffect
extends MmReplacementEffect
## "If a [sources] source would deal [noncombat] damage to [recipients], it deals that much
## damage plus [amount] instead" (CR 614.1a): the same damage, from the same source to the same
## recipient, [member amount] more. A DamageIncreaseAbility generates it. Damage of 0 is no
## damage (CR 120.8), and what deals damage makes no event for it, so none is made into some.

## Only damage from sources this matches; null means any source.
@export var sources: MmFilter = null
## Only damage to recipients this matches; null means any permanent or player.
@export var recipients: MmFilter = null
## Only noncombat damage, as "would deal noncombat damage" says.
@export var is_noncombat_only: bool = false
## How much more damage is dealt.
@export var amount: int = 1


func applies_to(state: MmGameState, event: MmEvent, active: ActiveReplacementEffect) -> bool:
	var damage: DamageEvent = event as DamageEvent
	if damage == null:
		return false
	if is_noncombat_only and damage.is_combat:
		return false
	var context: MmEffectContext = MmEffectContext.new(active.controller_id, active.source_object_id)
	if recipients != null and not recipients.matches(state, damage.recipient, context):
		return false
	return sources == null or sources.matches(state, MmReference.to_object(damage.source_object_id), context)


func replace(_state: MmGameState, event: MmEvent, _active: ActiveReplacementEffect) -> Array[MmEvent]:
	var damage: DamageEvent = event as DamageEvent
	var increased: DamageEvent = damage.copy()  # Engine ADR 0128: still dealt by the same spell or ability.
	increased.amount = damage.amount + amount
	var events: Array[MmEvent] = [increased]
	return events


func describe() -> String:
	return "deal %d more damage" % amount
