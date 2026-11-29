class_name DealsCombatDamageTrigger
extends MmTrigger
## "Whenever [filter] deals combat damage to a player" (CR 510.2, 603.2), as Briar Hydra's
## "Whenever this creature deals combat damage to a player, put X +1/+1 counters on target
## creature you control": a DamageEvent of combat damage to a player, from a source that
## matches [member filter]. Each source deals its combat damage to each recipient in one event
## (CR 510.2), so a creature triggers it once in each combat damage step it damages a player
## in: once with trample over a blocker, twice with double strike (CR 510.4). Prevented damage
## is never dealt (CR 615.1) and a source dealing 0 deals no damage (CR 120.8), so neither
## triggers it, and noncombat damage never does. "That creature" is the source and "that
## player" the player it damaged.
## Later: combat damage to a creature, damage that need not be combat damage, and "one or more
## creatures deal combat damage", once a card says so.

## The source of the damage, as it is when it deals it; IsSourceFilter is "this creature".
## Null matches any source.
@export var filter: MmFilter = null


func matches(state: MmGameState, event: MmEvent, context: MmEffectContext) -> bool:
	var damage: DamageEvent = event as DamageEvent
	if damage == null or not damage.is_combat or damage.amount <= 0 or not damage.recipient.is_player():
		return false
	return filter == null or filter.matches(state, MmReference.to_object(damage.source_object_id), context)


func triggering_player_id(_state: MmGameState, event: MmEvent) -> int:
	var damage: DamageEvent = event as DamageEvent
	return MmGameState.NO_PLAYER if damage == null or not damage.recipient.is_player() else damage.recipient.id


func triggering_object_id(event: MmEvent) -> int:
	var damage: DamageEvent = event as DamageEvent
	return 0 if damage == null else damage.source_object_id
