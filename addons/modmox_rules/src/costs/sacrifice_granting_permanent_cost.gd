class_name SacrificeGrantingPermanentCost
extends MmCost
## "Sacrifice [the permanent that grants this ability]" (CR 701.21a), as the ability Citizen's
## Crowbar gives equipped creature says: "{W}, {T}, Sacrifice Citizen's Crowbar: Destroy target
## artifact or enchantment." The ability's source is the creature that has it, and pays its
## {T}; what is sacrificed is the permanent whose ContinuousStaticAbility gives the source the
## very ability this cost is part of (granting_permanent()). Each Run Card is its own Card
## Definition (ADR 0004), so with two Crowbars on one creature each ability sacrifices its own.
## Payable only while the payer controls that permanent on the battlefield. It is not
## destruction, so indestructible and regeneration never stop it.
# Later: two permanents sharing one Card Definition, as a token copy of a Crowbar would, both
# granting the same creature: each ability would sacrifice the first of them in ID order.


func can_pay(state: MmGameState, source: MmGameObject, payer_id: int) -> bool:
	var granting: MmGameObject = granting_permanent(state, source)
	return granting != null and granting.controller_id == payer_id  # CR 701.21a


## Sacrifices the permanent that grants the ability. ADR 0008: it is a new object in the
## graveyard, and the ability, already on the stack, goes on regardless (CR 602.2).
func pay(state: MmGameState, source: MmGameObject, _payer_id: int, _chosen: Array[int]) -> void:
	var granting: MmGameObject = granting_permanent(state, source)
	state.perform(ZoneChangeEvent.new(granting, state.player(granting.owner_id).graveyard, MmZone.BOTTOM,
		ZoneChangeEvent.Reason.SACRIFICE))


## The permanent whose static ability gives [param source] the ability this cost is part of,
## now, or null when none does: the first such permanent on the battlefield in ID order.
func granting_permanent(state: MmGameState, source: MmGameObject) -> MmGameObject:
	if source == null or source.zone() != state.battlefield:
		return null
	var ids: Array[int] = state.battlefield.object_ids()
	ids.sort()
	for id: int in ids:
		var permanent: MmGameObject = state.object(id)
		var context: MmEffectContext = MmEffectContext.new(permanent.controller_id, permanent.id)
		for ability: MmAbility in state.characteristics_of(permanent).abilities:
			var anthem: ContinuousStaticAbility = ability as ContinuousStaticAbility
			if anthem == null or (anthem.condition != null and not anthem.condition.is_true(state, context)):
				continue
			for continuous: MmContinuousEffect in anthem.effects:
				var gain: GainAbilitiesContinuousEffect = continuous as GainAbilitiesContinuousEffect
				if gain != null and _grants_this(gain) and _reaches(state, gain, context, source):
					return permanent
	return null


## Whether [param gain] gives an ability whose cost holds this very cost.
func _grants_this(gain: GainAbilitiesContinuousEffect) -> bool:
	for granted: MmAbility in gain.abilities:
		var activated: ActivatedAbility = granted as ActivatedAbility
		if activated != null and activated.costs.has(self):
			return true
	return false


static func _reaches(state: MmGameState, gain: GainAbilitiesContinuousEffect, context: MmEffectContext,
		source: MmGameObject) -> bool:
	for found: MmReference in gain.affected.select(state, context):
		if found.is_object() and found.id == source.id:
			return true
	return false
