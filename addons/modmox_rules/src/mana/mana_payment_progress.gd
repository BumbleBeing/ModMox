class_name ManaPaymentProgress
extends RefCounted
## A mana cost being paid one step at a time (CR 601.2g-h): what one player still owes, the
## PayManaDecision that asks for the next step, and how its answer pays. Casting pays its
## mana this way, and so does a "you may pay {X}" as it resolves (ADR 0061), so the two pay
## alike. A mana ability with mana in its cost, as Prophetic Prism's, activated to pay, is
## paid for with a payment of its own made inside this one, which asks every step until it
## is paid, and its mana then pays this one (engine ADR 0122).

var player_id: int
var remaining_generic: int = 0
var remaining_symbols: Array[MmMana.Type] = []
## The hybrid symbols still owed (CR 107.4e, ADR 0077).
var remaining_hybrid_symbols: Array[Vector2i] = []
## The permanent whose own {T} is part of the cost this mana is paid for, or 0. It cannot
## tap for this mana too ([method ManaPayment.pays_while_paying]).
var tapping_source_id: int = 0
## Whether this is the mana of a spell with improvise (CR 702.126a, engine ADR 0099), so
## each untapped artifact the payer controls may pay {1} of the generic mana owed.
var improvises: bool = false
## Whether this is the mana of a spell with convoke (CR 702.51a, engine ADR 0113), so each
## untapped creature the payer controls may pay one mana of a color it has, or {1}.
var convokes: bool = false
## The permanents whose {T} the costs around this payment will pay, as the Prophetic Prism
## whose {1} this is (engine ADR 0122): they make no mana for it, and none of their mana
## abilities is activated to pay it. Empty but for a payment inside another.
var kept_untapped_ids: Array[int] = []
## The permanent whose mana ability's mana cost this is (engine ADR 0122), or 0.
var paid_for_source_id: int = 0
## A mana ability activated to pay whose cost waits for a choice (engine ADR 0105) or for
## its mana to be paid (engine ADR 0122), or null.
var _activation: ManaAbilityActivation = null
## The payment of [member _activation]'s mana, while it is made, or null.
var _activation_payment: ManaPaymentProgress = null


func _init(paying_player_id: int, generic: int = 0, symbols: Array[MmMana.Type] = [],
		hybrids: Array[Vector2i] = []) -> void:
	player_id = paying_player_id
	remaining_generic = generic
	remaining_symbols = symbols.duplicate()
	remaining_hybrid_symbols = hybrids.duplicate()


## [param cost] owed by [param paying_player_id], or nothing owed for a null cost.
static func of_cost(paying_player_id: int, cost: MmManaCost) -> ManaPaymentProgress:
	if cost == null:
		return ManaPaymentProgress.new(paying_player_id)
	return ManaPaymentProgress.new(paying_player_id, cost.generic, cost.symbols, cost.hybrid_symbols)


func copy() -> ManaPaymentProgress:
	var progress: ManaPaymentProgress = ManaPaymentProgress.new(player_id, remaining_generic, remaining_symbols,
		remaining_hybrid_symbols)
	progress.tapping_source_id = tapping_source_id
	progress.improvises = improvises
	progress.convokes = convokes
	progress.kept_untapped_ids = kept_untapped_ids.duplicate()
	progress.paid_for_source_id = paid_for_source_id
	progress._activation = null if _activation == null else _activation.copy()
	progress._activation_payment = null if _activation_payment == null else _activation_payment.copy()
	return progress


## Whether everything is paid, and no mana ability activated to pay still waits.
func is_paid() -> bool:
	return _activation == null and remaining_generic == 0 and remaining_symbols.is_empty() \
		and remaining_hybrid_symbols.is_empty()


## Whether a mana ability activated to pay, here or in a payment inside this one, waits for
## its cost's choice (engine ADR 0105), which [method choice] asks before any other step.
func is_choosing() -> bool:
	if _activation_payment != null:
		return _activation_payment.is_choosing()
	return _activation != null


## What the mana ability activated to pay asks before it is paid, here or in a payment inside
## this one, or null when none waits.
func choice(state: MmGameState) -> MmPendingDecision:
	if _activation_payment != null:
		return _activation_payment.choice(state)
	return null if _activation == null else _activation.choice(state)


## Pays the waiting mana ability with the permanents in [param chosen], and its mana pays
## what it can of the cost it was activated for.
func answer_choice(state: MmGameState, chosen: Array[int]) -> void:
	if _activation_payment != null:
		_activation_payment.answer_choice(state, chosen)
		_carry_on_activation(state)
		return
	_finish_activation(state, chosen)


## The next step of the payment, the innermost one being made, or null when nothing on offer
## can pay what it still owes.
func decision(state: MmGameState) -> PayManaDecision:
	if _activation_payment != null:
		return _activation_payment.decision(state)
	var options: Array[MmAction] = _options(state)
	if options.is_empty():
		return null
	var paying: PayManaDecision = PayManaDecision.new(player_id, options, remaining_generic, remaining_symbols,
		remaining_hybrid_symbols, tapping_source_id)
	paying.paid_for_source_id = paid_for_source_id
	paying.kept_untapped_ids = kept_untapped_ids.duplicate()
	return paying


## Pays with the action at [param index] of [param paying], a validated answer, in the
## innermost payment being made.
func apply_answer(state: MmGameState, paying: PayManaDecision, index: int) -> void:
	if _activation_payment != null:
		_activation_payment.apply_answer(state, paying, index)
		_carry_on_activation(state)
		return
	var action: MmAction = paying.actions[index]
	if action is PayWithManaAction:
		_spend(state, (action as PayWithManaAction).unit_index)
	elif action is ActivateAbilityAction:
		_pay_with_mana_ability(state, action as ActivateAbilityAction)
	elif action is ImproviseAction:
		# CR 702.126a: the artifact taps and pays for {1}.
		state.perform(TapEvent.new((action as ImproviseAction).object_id))
		remaining_generic -= 1
	elif action is ConvokeAction:
		# CR 702.51a: the creature taps and pays for {1} or one mana of its color.
		var convoking: ConvokeAction = action as ConvokeAction
		state.perform(TapEvent.new(convoking.object_id))
		_pay_as(convoking.mana_type)


## Activates the mana ability [param action] names, as a step of this payment: at priority,
## where the payment owes nothing, its mana goes to the pool (engine ADR 0105, 0122).
func activate(state: MmGameState, action: ActivateAbilityAction) -> void:
	_pay_with_mana_ability(state, action)


## Unit spends from the pool first, then mana abilities, then improvise's artifacts, each in
## a fixed order (ADR 0012).
## Only what pays something still owed is offered, except that a mana ability adding mana
## of any color is offered in every color, in WUBRG order, once any color would pay
## something (ADR 0072): mana that pays nothing goes to the pool (CR 605.3a). One with mana
## in its cost is offered only while that mana could be paid besides it (engine ADR 0122).
func _options(state: MmGameState) -> Array[MmAction]:
	var options: Array[MmAction] = []
	var pool: Array[MmMana] = state.player(player_id).mana_pool()
	for unit_index: int in pool.size():
		if _paid_by(pool[unit_index].type) != ManaPayment.CANNOT_PAY:
			options.append(PayWithManaAction.new(unit_index))
	for source: MmGameObject in ManaPayment.sorted_sources_of(state, player_id):
		if kept_untapped_ids.has(source.id):
			continue
		var abilities: Array[MmAbility] = state.characteristics_of(source).abilities
		for ability_index: int in abilities.size():
			var ability: ActivatedAbility = abilities[ability_index] as ActivatedAbility
			if ability == null \
					or not ManaPayment.pays_while_paying(state, source, ability, ability_index, tapping_source_id):
				continue
			var paid_for: MmManaCost = ability.mana_to_pay(state, source)
			if paid_for != null and not ManaPayment.can_afford(state, player_id, paid_for, ability.tapping_source_id(source),
					false, false, _kept_inside()):
				continue  # Engine ADR 0122: its own mana must be payable.
			var activations: Array[MmAction] = ActivateAbilityAction.each_for(source.id, ability_index, ability, state)
			for activation: MmAction in activations:
				if _pays_something(state, ability, activation as ActivateAbilityAction):
					options.append_array(activations)
					break
	if improvises and remaining_generic > 0:
		# CR 702.126a, engine ADR 0099. Later: improvise only once the mana abilities are
		# done, once a mana ability makes more for tapped artifacts; until then the order
		# changes nothing.
		for artifact: MmGameObject in ManaPayment.improvisers_of(state, player_id):
			options.append(ImproviseAction.new(artifact.id))
	if convokes:
		# CR 702.51a, engine ADR 0113: each color the creature has that pays something, but
		# only one way to pay generic mana alone.
		for creature: MmGameObject in ManaPayment.convokers_of(state, player_id):
			var pays_generic_already: bool = false
			for convoked: int in ManaPayment.convoke_types_of(state, creature):
				var paid: int = ManaPayment.PAYS_GENERIC if convoked == MmMana.NO_TYPE else _paid_by(convoked as MmMana.Type)
				if paid == ManaPayment.CANNOT_PAY or (paid == ManaPayment.PAYS_GENERIC and remaining_generic <= 0):
					continue
				if paid == ManaPayment.PAYS_GENERIC:
					if pays_generic_already:
						continue
					pays_generic_already = true
				options.append(ConvokeAction.new(creature.id, convoked))
	return options


## Whether some of the mana [param activation] of [param ability] would make pays something
## still owed.
func _pays_something(state: MmGameState, ability: ActivatedAbility, activation: ActivateAbilityAction) -> bool:
	var context: MmEffectContext = MmEffectContext.new(player_id, activation.object_id)
	context = context.with_chosen_mana_type(activation.mana_type)
	for type: MmMana.Type in ManaPayment.mana_made_by(state, ability, context):
		if _paid_by(type) != ManaPayment.CANNOT_PAY:
			return true
	return false


## Spends the pool unit at [param unit_index] on whatever it should pay.
func _spend(state: MmGameState, unit_index: int) -> void:
	var type: MmMana.Type = state.player(player_id).mana_pool()[unit_index].type
	var paid: int = _paid_by(type)
	assert(paid != ManaPayment.CANNOT_PAY, "That mana cannot pay anything still owed.")
	state.perform(ManaSpentEvent.new(player_id, unit_index))
	if paid == ManaPayment.PAYS_GENERIC:
		remaining_generic -= 1
	elif paid == ManaPayment.PAYS_HYBRID:
		remaining_hybrid_symbols.remove_at(MmManaCost.hybrid_index_in(remaining_hybrid_symbols, type))
	else:
		remaining_symbols.remove_at(paid)


## CR 605.3a: mana abilities may be activated while paying. The new mana goes straight to
## the cost; whatever the cost no longer needs stays in the pool, as mana of any color does
## in a color owed nothing. Mana in its cost is paid first, with a payment of its own inside
## this one (engine ADR 0122), its source and those of the costs around it kept out of it.
func _pay_with_mana_ability(state: MmGameState, action: ActivateAbilityAction) -> void:
	_activation = ManaAbilityActivation.new(action)
	var mana: MmManaCost = _activation.mana_to_pay(state)
	if mana != null:
		_activation_payment = ManaPaymentProgress.of_cost(player_id, mana)
		_activation_payment.tapping_source_id = _activation.tapping_source_id(state)
		_activation_payment.kept_untapped_ids = _kept_inside()
		_activation_payment.paid_for_source_id = action.object_id
	_carry_on_activation(state)


## Finishes the mana ability activated to pay once nothing more waits: its mana paid, and
## the choice its cost asks, if any, answered (engine ADR 0105), which answer_choice() does.
func _carry_on_activation(state: MmGameState) -> void:
	if _activation_payment != null:
		if not _activation_payment.is_paid():
			return
		_activation_payment = null
	if _activation.choice(state) != null:
		return
	_finish_activation(state, [])


## Pays the rest of the waiting mana ability's cost, with [param chosen] for its choice, and
## spends its mana on what it can pay.
func _finish_activation(state: MmGameState, chosen: Array[int]) -> void:
	var activation: ManaAbilityActivation = _activation
	_activation = null
	var pool_size_before: int = state.player(player_id).mana_pool().size()
	activation.finish(state, chosen)
	_spend_new_mana(state, pool_size_before)


## The permanents a payment inside this one keeps out: those this one does, and the one its
## own cost taps.
func _kept_inside() -> Array[int]:
	var kept: Array[int] = kept_untapped_ids.duplicate()
	if tapping_source_id != 0:
		kept.append(tapping_source_id)
	return kept


## Spends each unit added to the pool from [param pool_size_before] on that would pay
## something still owed, leaving the rest in the pool.
func _spend_new_mana(state: MmGameState, pool_size_before: int) -> void:
	var unit_index: int = pool_size_before
	while unit_index < state.player(player_id).mana_pool().size():
		var type: MmMana.Type = state.player(player_id).mana_pool()[unit_index].type
		if _paid_by(type) == ManaPayment.CANNOT_PAY:
			unit_index += 1
		else:
			_spend(state, unit_index)


## Takes off what a creature tapped for convoke pays as [param mana_type]: what a unit of
## that color would, or {1} for MmMana.NO_TYPE (engine ADR 0113).
func _pay_as(mana_type: int) -> void:
	var paid: int = ManaPayment.PAYS_GENERIC if mana_type == MmMana.NO_TYPE else _paid_by(mana_type as MmMana.Type)
	assert(paid != ManaPayment.CANNOT_PAY, "That convoke cannot pay anything still owed.")
	if paid == ManaPayment.PAYS_GENERIC:
		remaining_generic -= 1
	elif paid == ManaPayment.PAYS_HYBRID:
		remaining_hybrid_symbols.remove_at(MmManaCost.hybrid_index_in(remaining_hybrid_symbols, mana_type as MmMana.Type))
	else:
		remaining_symbols.remove_at(paid)


## What a unit of [param type] would pay of what is still owed (ManaPayment.symbol_paid_by()).
func _paid_by(type: MmMana.Type) -> int:
	return ManaPayment.symbol_paid_by(type, remaining_symbols, remaining_generic, remaining_hybrid_symbols)
