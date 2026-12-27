class_name ReplacementRules
extends RefCounted
## Which replacement and prevention effects apply to an event about to be performed, who
## chooses among them, and when no choice needs asking (CR 616, ADR 0019).
##
## Later: self-replacement effects, which apply first (CR 614.15), and the other ordering
## categories of CR 616.1a-d, once a card has one.


## Every effect that applies to [param event] and has not already applied to it
## ([param applied_keys], CR 616.2): created effects in the order they were created, then
## those static abilities generate, in object ID order, then those the game rules generate.
## No prevention effect applies while damage can't be prevented (CR 615.12).
static func applicable(state: MmGameState, event: MmEvent, applied_keys: PackedStringArray) -> Array[ActiveReplacementEffect]:
	var found: Array[ActiveReplacementEffect] = []
	var can_prevent: bool = state.can_damage_be_prevented()
	for active: ActiveReplacementEffect in state.replacement_effects + _from_static_abilities(state, event) \
			+ _from_rules(state, event):
		# CR 615.12: while damage can't be prevented, no prevention applies, and no shield is used up.
		if not can_prevent and active.effect is PreventDamageReplacementEffect:
			continue
		if not applied_keys.has(active.key()) and active.effect.applies_to(state, event, active):
			found.append(active)
	return found


## The effect to apply without asking, or null when the affected player must choose
## (CR 616.1). A choice is needed only when the order could change the game: not for a
## single effect, nor when all of them prevent everything and are never used up, nor when
## they are all interchangeable, nor when each only adds counters to an entering permanent,
## which come to the same in any order (A146). Then the earliest one applies.
static func automatic_choice(choices: Array[ActiveReplacementEffect]) -> ActiveReplacementEffect:
	var all_prevent_everything: bool = true
	var all_interchangeable: bool = true
	var all_add_counters: bool = true
	var earliest: ActiveReplacementEffect = choices[0]
	for active: ActiveReplacementEffect in choices:
		all_prevent_everything = all_prevent_everything and active.effect.prevents_everything(active)
		all_interchangeable = all_interchangeable and active.content_key() == choices[0].content_key()
		all_add_counters = all_add_counters and active.effect is EntersWithCountersReplacementEffect
		if active.timestamp < earliest.timestamp:
			earliest = active
	return earliest if choices.size() == 1 or all_prevent_everything or all_interchangeable or all_add_counters else null


## CR 616.1: the player affected by [param event] chooses: a player being dealt damage, or
## the controller of the object being dealt damage or destroyed, or of the permanent an object
## entering the battlefield would be.
static func affected_player_id(state: MmGameState, event: MmEvent) -> int:
	var damage: DamageEvent = event as DamageEvent
	if damage != null:
		if damage.recipient.is_player():
			return damage.recipient.id
		return state.object_or_last_known(damage.recipient.id).controller_id
	var drawing: DrawCardEvent = event as DrawCardEvent
	if drawing != null:
		return drawing.player_id  # CR 616.1: the player who would draw.
	var created: TokenCreatedEvent = event as TokenCreatedEvent
	if created != null:
		return created.player_id  # CR 616.1: the controller of the token it would be.
	var moved: ZoneChangeEvent = event as ZoneChangeEvent
	assert(moved != null, "No player is affected by %s." % event.describe())
	return moved.arriving_controller_id(state)


## The ability that asks whether to pay for [param entering] to enter untapped, read where it
## is now, standing for what it would have on the battlefield (CR 614.12, ADR 0052), or null.
static func entry_payment_of(state: MmGameState, entering: MmGameObject) -> AsEntersPayOrEntersTappedAbility:
	return state.characteristics_of(entering).ability_of(AsEntersPayOrEntersTappedAbility) as AsEntersPayOrEntersTappedAbility


## The effects the game rules generate for [param event]: a stun counter's, for a permanent
## with one that would become untapped (CR 122.1d, ADR 0107).
static func _from_rules(state: MmGameState, event: MmEvent) -> Array[ActiveReplacementEffect]:
	var found: Array[ActiveReplacementEffect] = []
	var untapping: UntapEvent = event as UntapEvent
	if untapping == null:
		return found
	var permanent: MmGameObject = state.object(untapping.object_id)
	if permanent != null and permanent.counters_of(MmCounter.Kind.STUN) > 0:
		found.append(ActiveReplacementEffect.of_rule(StunReplacementEffect.new(), permanent, "stun"))
	return found


## The effects static abilities generate right now: protection's prevention (CR 702.16e),
## a permanent's replacement of its controller's draws (engine ADR 0097), a damage increase
## of a permanent or of an Emblem in the command zone (CR 114.4), and the effects an object entering the battlefield generates for its own entering, read
## from its characteristics where it is now, standing for those it would have on the
## battlefield (CR 614.12).
# Later: an effect that grants an ability only on the battlefield, which CR 614.12 says an
# entering permanent already has, once a card has one.
static func _from_static_abilities(state: MmGameState, event: MmEvent) -> Array[ActiveReplacementEffect]:
	var found: Array[ActiveReplacementEffect] = []
	var moved: ZoneChangeEvent = event as ZoneChangeEvent
	if moved != null and moved.to_zone_kind == MmZone.Kind.BATTLEFIELD and state.object(moved.object_id) != null:
		var entering: MmGameObject = state.object(moved.object_id)
		var own: Array[MmAbility] = state.characteristics_of(entering).abilities
		for index: int in own.size():
			var enters_tapped: EntersTappedAbility = own[index] as EntersTappedAbility
			if enters_tapped != null:
				found.append(ActiveReplacementEffect.of_static(enters_tapped.replacement(), entering, index))
			var with_counters: EntersWithCountersAbility = own[index] as EntersWithCountersAbility
			if with_counters != null:
				found.append(ActiveReplacementEffect.of_static(with_counters.replacement(), entering, index))
			var modular: ModularAbility = own[index] as ModularAbility
			if modular != null:
				# Engine ADR 0125: modular's static half, which the triggered ability carries.
				found.append(ActiveReplacementEffect.of_static(modular.replacement(), entering, index))
			var unless_paid: AsEntersPayOrEntersTappedAbility = own[index] as AsEntersPayOrEntersTappedAbility
			if unless_paid != null and not moved.entry_cost_paid:
				# ADR 0052: unpaid, or never asked, it enters tapped.
				found.append(ActiveReplacementEffect.of_static(unless_paid.replacement(), entering, index))
		return found
	if moved != null and moved.from_zone_kind == MmZone.Kind.BATTLEFIELD and state.object(moved.object_id) != null:
		# Gloomshrieker's "If this creature would die, exile it instead": its own permanent's.
		var leaving: MmGameObject = state.object(moved.object_id)
		var abilities_leaving: Array[MmAbility] = state.characteristics_of(leaving).abilities
		for index: int in abilities_leaving.size():
			var exiled_instead: ExileInsteadOfDyingAbility = abilities_leaving[index] as ExileInsteadOfDyingAbility
			if exiled_instead != null:
				found.append(ActiveReplacementEffect.of_static(exiled_instead.replacement(), leaving, index))
		return found
	var permanents: Array[MmGameObject] = MmGameObject.sort_by_id(state.battlefield.objects())
	if event is DrawCardEvent:
		for permanent: MmGameObject in permanents:
			var abilities: Array[MmAbility] = state.characteristics_of(permanent).abilities
			for index: int in abilities.size():
				var replacing: DrawReplacementAbility = abilities[index] as DrawReplacementAbility
				if replacing != null:
					var active: ActiveReplacementEffect = ActiveReplacementEffect.of_static(replacing.replacement(), permanent, index)
					# Locked to no object: whose draw it is decides, so two the same are
					# interchangeable (A146).
					active.affected = []
					found.append(active)
		return found
	if not event is DamageEvent:
		return found  # Only protection and damage increases are left, and they apply only to damage.
	for permanent: MmGameObject in permanents:
		var abilities: Array[MmAbility] = state.characteristics_of(permanent).abilities
		for index: int in abilities.size():
			var protection: ProtectionAbility = abilities[index] as ProtectionAbility
			if protection != null:
				found.append(ActiveReplacementEffect.of_static(protection.prevention(), permanent, index))
	# CR 114.4: an Emblem's abilities work from the command zone, which the layer system reads too.
	var holders: Array[MmGameObject] = permanents + state.command.objects()
	MmGameObject.sort_by_id(holders)
	for holder: MmGameObject in holders:
		var abilities: Array[MmAbility] = state.characteristics_of(holder).abilities
		for index: int in abilities.size():
			var increasing: DamageIncreaseAbility = abilities[index] as DamageIncreaseAbility
			if increasing != null:
				var active: ActiveReplacementEffect = ActiveReplacementEffect.of_static(increasing.replacement(), holder, index)
				# Locked to no object: its filters decide whose damage it is (A146).
				active.affected = []
				found.append(active)
	return found
