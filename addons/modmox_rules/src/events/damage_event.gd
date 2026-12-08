class_name DamageEvent
extends MmEvent
## A source deals damage to a player, who loses that much life (CR 120.3a), or to a
## creature, which has that much damage marked on it (CR 120.3e). When the source has
## lifelink, its controller gains that much life as well (CR 120.3f). Damage a creature is
## dealt beyond lethal damage is excess damage (CR 120.10), worked out as it is dealt, after
## every replacement and prevention effect has changed it, and added to the spell or ability
## whose effect dealt it (engine ADR 0128).

var source_object_id: int
var recipient: MmReference
var amount: int
## Whether this is combat damage (CR 510.2), which some abilities care about.
var is_combat: bool
## Whether the source had deathtouch, set when the event is applied (CR 702.2b).
var is_deathtouch: bool = false
## Whether the source had lifelink, set when the event is applied (CR 702.15b).
var is_lifelink: bool = false
## The spell or ability on the stack whose effect deals this damage, by its ID there, which
## keeps the excess damage dealt "this way" (engine ADR 0128); 0 for damage no resolving spell
## or ability deals, such as combat damage.
var resolving_object_id: int = 0
## How much of the damage was beyond lethal damage to the creature dealt it (CR 120.4a, 120.10,
## 702.2c), set when the event is applied; 0 for a player.
var excess: int = 0


func _init(damage_source_id: int, damaged: MmReference, damage: int, combat_damage: bool = false) -> void:
	source_object_id = damage_source_id
	recipient = damaged
	amount = damage
	is_combat = combat_damage


func apply(state: MmGameState) -> void:
	var source: MmGameObject = state.object_or_last_known(source_object_id)
	is_deathtouch = source != null and state.characteristics_of(source).has_ability(DeathtouchAbility)
	if recipient.is_player():
		state.player(recipient.id).lose_life(amount)
	else:
		var damaged: MmGameObject = state.object(recipient.id)
		excess = _beyond_lethal(state, damaged)
		damaged.mark_damage(amount)
		if is_deathtouch:
			damaged.mark_deathtouch_damage()
		var resolving: MmGameObject = state.object(resolving_object_id) if resolving_object_id != 0 else null
		if excess > 0 and resolving != null:
			resolving.record_excess_damage(excess)  # Engine ADR 0128.
	is_lifelink = source != null and state.characteristics_of(source).has_ability(LifelinkAbility)
	if is_lifelink:
		state.player(source.controller_id).gain_life(amount)


## A copy of this damage, not yet applied, for a replacement or prevention effect to change
## (ADR 0019): the same damage, still dealt by the same spell or ability, so what replaces it
## is dealt "this way" too (engine ADR 0128).
func copy() -> DamageEvent:
	var copied: DamageEvent = new(source_object_id, recipient, amount, is_combat)
	copied.resolving_object_id = resolving_object_id
	return copied


func describe() -> String:
	return "%sDAMAGE: object %d deals %d to %s" % ["COMBAT " if is_combat else "", source_object_id, amount, recipient.describe()]


## CR 120.10: how much of this damage is beyond lethal damage to [param creature], worked out
## before it is marked: beyond its toughness less the damage already marked on it, all of it
## once that is lethal already, and from a source with deathtouch beyond 1 (CR 120.4a, 702.2c).
## Indestructible changes nothing, since lethal damage is measured against toughness.
func _beyond_lethal(state: MmGameState, creature: MmGameObject) -> int:
	var characteristics: MmCharacteristics = state.characteristics_of(creature)
	if not characteristics.has_card_type(MmCardTypes.CardType.CREATURE):
		return 0
	var lethal: int = maxi(0, characteristics.toughness - creature.damage_marked)
	if lethal > 0 and is_deathtouch:
		lethal = 1
	return maxi(0, amount - lethal)
