class_name CastProcedure
extends RefCounted
## Casting a spell (CR 601.2) or activating an ability that uses the stack (CR 602.2):
## announce it onto the stack, choose its mode if it is modal, choose its targets, make
## any choice a part of its cost asks (paying that part then), then pay its mana one step
## at a time, then make any choice an additional cost asks (engine ADR 0086) and pay the
## rest of its cost. A card cast from its graveyard is cast for its flashback cost
## (CR 702.34a) or its escape cost (CR 702.138a, engine ADR 0131), and one cast from the top
## of its library uses up a permission to (ADR 0054). An Adventurer card may be cast as its
## Adventure (CR 715.3), and a card with overload overloaded (CR 702.96a, engine ADR 0126).
## When the payment can no longer be finished it reports itself stuck, and the engine
## rewinds the whole attempt (CR 728, ADR 0015).

enum Stage { CHOOSE_MODE, CHOOSE_TARGETS, PAY_MANA, DONE, STUCK, PAY_COSTS, CHOOSE_X, PAY_COSTS_AFTER_MANA }

var _state: MmGameState
var _player_id: int
var _stack_object_id: int
## The permanent, Emblem or Potion whose ability is being activated, or 0 for a spell, and
## the ability's place among its abilities.
var _source_object_id: int = 0
var _ability_index: int = 0
var _ability: MmAbility
var _target_requirements: Array[TargetRequirement] = []
var _next_target: int = 0
## The mana still owed (CR 601.2g-h), nothing until the cost is known.
var _payment: ManaPaymentProgress
var _stage: Stage = Stage.CHOOSE_TARGETS
## The mana cost of a spell with {X} in it, whose X is still to be chosen or was (ADR 0076),
## or null. Card data, never changed.
var _x_cost: MmManaCost = null
## The parts of the cost that are not mana (CR 601.2h): an ability's costs, or a flashback
## cost's, then a spell's additional costs. Those that ask a choice are paid as it is
## answered, the rest once the mana is.
var _costs: Array[MmCost] = []
## How many of [member _costs] are asked before the mana (ADR 0048). The rest, a spell's
## additional costs, are asked once it is paid (CR 601.2g-h, engine ADR 0086).
var _costs_before_mana: int = 0
var _next_cost: int = 0
var _paid_cost_indexes: Array[int] = []
## How many cards the cost at [member _next_cost] has exiled so far, for a cost that exiles
## several (ExileFromGraveyardCost.count).
var _exiled_for_next_cost: int = 0
## The target requirement whose targets are still to be divided among (CR 601.2d, engine
## ADR 0115), or -1, and the amount read as they were chosen.
var _dividing: int = -1
var _divided_amount: int = 0


## Begins casting [param card] from [param player_id]'s hand, from their graveyard for its
## flashback cost, or from the top of their library with a permission, which is used now
## (CR 601.3, ADR 0054): CR 601.2a moves it to the stack. [param as_adventure] casts it as its
## Adventure, with only the Adventure's characteristics (CR 715.3a-b, engine ADR 0078), and
## [param bestowed] as an Aura spell for its bestow cost (CR 702.103a-b, engine ADR 0089), and
## [param for_alternative_cost] for its AlternativeCostAbility's cost (CR 118.9, engine ADR
## 0093), whose costs that ask a choice are asked before the mana, as a flashback cost's are.
## [param without_paying] casts it "without paying its mana cost" as an effect resolves
## (CR 118.9, engine ADR 0104): no mana, so X is 0 (CR 107.3b), and from a graveyard no
## flashback cost either (CR 118.9a), its additional costs still paid; and
## [param exiled_instead_of_graveyard] marks it to be exiled if it would be put into its
## owner's graveyard. [param for_other_additional_cost] pays the other choice of its
## AdditionalCostAbility, "or pay {3}" (CR 601.2b, engine ADR 0086's second addendum).
## [param flashback_index] picks which of its flashbacks a card in a graveyard is cast with,
## its first, second and so on (CR 118.9, engine ADR 0048's addendum). [param overloaded]
## casts it for its overload cost with every "target" made "each", so it chooses none
## (CR 702.96a-b, engine ADR 0126). [param escaped] casts a card in a graveyard for its escape
## cost instead of a flashback cost (CR 702.138a, engine ADR 0131), whose costs that ask a
## choice are asked before the mana, as a flashback cost's are; it leaves the stack as any
## spell does.
static func cast_spell(state: MmGameState, player_id: int, card: MmGameObject, as_adventure: bool = false,
		bestowed: bool = false, for_alternative_cost: bool = false, without_paying: bool = false,
		exiled_instead_of_graveyard: bool = false, for_other_additional_cost: bool = false,
		flashback_index: int = 0, overloaded: bool = false, escaped: bool = false) -> CastProcedure:
	var characteristics: MmCharacteristics = state.characteristics_of(card)
	if as_adventure:
		characteristics = characteristics.adventure
	elif bestowed:
		characteristics = BestowRules.as_bestowed(state, card)
	elif overloaded:
		characteristics = OverloadRules.as_overloaded(state, card)
	var procedure: CastProcedure = CastProcedure.new(state, player_id)
	var spell: SpellAbility = spell_ability_of(characteristics)
	procedure._ability = spell
	if spell != null and spell.is_modal():
		procedure._stage = Stage.CHOOSE_MODE  # CR 601.2b: the mode comes before targets.
	elif spell != null:
		procedure._target_requirements = spell.targets
	# CR 601.2f: the total cost is fixed now. Choosing modes and targets first, as the rules
	# order it, can change nothing it counts, but for a reduction that reads the targets,
	# which is taken off once they are chosen (engine ADR 0050's third addendum). Later:
	# cost increases.
	var mana: MmManaCost = null if without_paying else mana_to_pay(state, player_id, card, as_adventure, bestowed,
		for_alternative_cost, for_other_additional_cost, flashback_index, overloaded, escaped)
	if mana != null and mana.x_count > 0:
		procedure._x_cost = mana
		if procedure._stage != Stage.CHOOSE_MODE:
			procedure._stage = Stage.CHOOSE_X  # CR 601.2b: X after any mode, before targets.
	var is_escape: bool = escaped and not without_paying
	var is_flashback: bool = card.zone().kind == MmZone.Kind.GRAVEYARD and not without_paying and not is_escape
	var costs: Array[MmCost] = []
	if is_escape:
		costs.append_array(escape_of(characteristics).costs)
	elif is_flashback:
		costs.append_array(flashback_of(characteristics, flashback_index).costs)
	elif for_alternative_cost:
		costs.append_array(alternative_cost_of(characteristics).costs)
	procedure._costs_before_mana = costs.size()
	costs.append_array(additional_costs_of(characteristics, for_other_additional_cost))
	procedure._costs = costs
	procedure._payment = ManaPaymentProgress.of_cost(player_id, mana)
	procedure._payment.improvises = improvises(characteristics)
	procedure._payment.convokes = convokes(characteristics)
	if card.zone().kind == MmZone.Kind.LIBRARY:
		var permission: Array[int] = top_of_library_permission(state, player_id, card)
		assert(not permission.is_empty(), "Nothing lets player %d cast %s from their library." % [player_id, characteristics.name])
		state.perform(CastPermissionUsedEvent.new(permission[0], permission[1], characteristics.name))
	var move: ZoneChangeEvent = ZoneChangeEvent.new(card, state.stack, MmZone.BOTTOM, ZoneChangeEvent.Reason.CAST)
	move.cast_with_flashback = is_flashback
	move.paid_optional_additional_cost = for_other_additional_cost and has_optional_additional_cost(characteristics)
	move.exiled_instead_of_graveyard = exiled_instead_of_graveyard
	move.cast_as_adventure = as_adventure
	move.is_bestowed = bestowed
	move.is_overloaded = overloaded
	state.perform(move)
	procedure._stack_object_id = move.new_object_id
	return procedure


## Begins activating ability [param ability_index] of [param source]: CR 602.2a puts the
## ability on the stack.
static func activate_ability(state: MmGameState, player_id: int, source: MmGameObject, ability_index: int) -> CastProcedure:
	var procedure: CastProcedure = CastProcedure.new(state, player_id)
	var ability: ActivatedAbility = state.characteristics_of(source).abilities[ability_index] as ActivatedAbility
	procedure._ability = ability
	procedure._target_requirements = ability.targets
	procedure._costs = ability.costs
	procedure._costs_before_mana = ability.costs.size()
	procedure._source_object_id = source.id
	procedure._ability_index = ability_index
	# CR 602.2b: an activation's mana is paid like a spell's (CR 601.2f-h), less any
	# reduction, fixed now (ADR 0050).
	procedure._payment = ManaPaymentProgress.of_cost(player_id, ability.mana_to_pay(state, source))
	procedure._payment.tapping_source_id = ability.tapping_source_id(source)
	var put: AbilityPutOnStackEvent = AbilityPutOnStackEvent.new(source.id, ability_index, player_id)
	state.perform(put)
	procedure._stack_object_id = put.new_object_id
	return procedure


## The mana [param player_id] pays to cast [param card] (CR 601.2f): its mana cost from the
## hand or the top of the library, or its flashback cost from its graveyard (an alternative cost, CR 118.9), less
## every cost reduction it has (CR 118.7, ADR 0050) and every SpellsCostLessAbility of a
## permanent or Emblem [param player_id] controls. Null when that cost has no mana in it.
## [param as_adventure]: its Adventure's mana cost and reductions (CR 715.3a).
## [param bestowed]: its bestow cost instead, an alternative cost (CR 118.9, 702.103a).
## [param for_alternative_cost]: its AlternativeCostAbility's mana instead (CR 118.9, engine
## ADR 0093). [param for_other_additional_cost]: with the mana of its additional cost's other
## choice added, "or pay {3}" (CR 601.2f, engine ADR 0086's second addendum), before any
## reduction is taken off. [param flashback_index]: from a graveyard, which of its flashbacks
## (engine ADR 0048's addendum). [param overloaded]: its overload cost instead, an alternative
## cost (CR 118.9, 702.96a, engine ADR 0126). [param escaped]: from a graveyard, its escape cost
## instead (CR 702.138a, engine ADR 0131).
static func mana_to_pay(state: MmGameState, player_id: int, card: MmGameObject, as_adventure: bool = false,
		bestowed: bool = false, for_alternative_cost: bool = false, for_other_additional_cost: bool = false,
		flashback_index: int = 0, overloaded: bool = false, escaped: bool = false) -> MmManaCost:
	var characteristics: MmCharacteristics = state.characteristics_of(card)
	if as_adventure:
		characteristics = characteristics.adventure
	var mana: MmManaCost = characteristics.mana_cost
	if bestowed:
		var bestow: BestowAbility = BestowRules.bestow_of(characteristics)
		mana = null if bestow == null else bestow.mana_cost
	elif for_alternative_cost:
		var alternative: AlternativeCostAbility = alternative_cost_of(characteristics)
		mana = null if alternative == null else alternative.mana_cost
	elif overloaded:
		var overload: OverloadAbility = OverloadRules.overload_of(characteristics)
		mana = null if overload == null else overload.mana_cost
	elif escaped:
		var escape: EscapeAbility = escape_of(characteristics)
		mana = null if escape == null else escape.mana_cost
	elif card.zone().kind == MmZone.Kind.GRAVEYARD:
		var flashback: FlashbackAbility = flashback_of(characteristics, flashback_index)
		mana = null if flashback == null else flashback.mana_for(characteristics.mana_cost)
	if mana == null:
		return null
	for ability: MmAbility in characteristics.abilities:
		var additional: AdditionalCostAbility = ability as AdditionalCostAbility
		if additional != null:
			mana = mana.plus(additional.mana_for(for_other_additional_cost))
	for ability: MmAbility in characteristics.abilities:
		var reducing: CostReductionAbility = ability as CostReductionAbility
		if reducing != null and not reducing.is_for_targets():
			mana = mana.reduced_by(reducing.reduction(state, card, player_id))
	# Engine ADR 0050's addendum: the caster's permanents and Emblems may make it cost less too.
	for source: MmGameObject in TriggerDetection.observers(state):
		if source.controller_id != player_id:
			continue
		for ability: MmAbility in state.characteristics_of(source).abilities:
			var cheaper: SpellsCostLessAbility = ability as SpellsCostLessAbility
			if cheaper != null:
				mana = mana.reduced_by(cheaper.reduction(state, player_id))
	return mana


## The least mana [param player_id] could pay to cast [param card] now, as mana_to_pay() works
## it out, less each reduction that reads the spell's targets (TargetsCondition) that some
## legal target could earn (engine ADR 0050's third addendum), so the engine and the Agent
## offer and plan a spell for its cheapest cast. The flags are mana_to_pay()'s.
static func least_mana_to_pay(state: MmGameState, player_id: int, card: MmGameObject, as_adventure: bool = false,
		bestowed: bool = false, for_alternative_cost: bool = false, for_other_additional_cost: bool = false,
		flashback_index: int = 0, overloaded: bool = false, escaped: bool = false) -> MmManaCost:
	var mana: MmManaCost = mana_to_pay(state, player_id, card, as_adventure, bestowed, for_alternative_cost,
		for_other_additional_cost, flashback_index, overloaded, escaped)
	if mana == null:
		return null
	var characteristics: MmCharacteristics = state.characteristics_of(card)
	if as_adventure:
		characteristics = characteristics.adventure
	elif bestowed:
		characteristics = BestowRules.as_bestowed(state, card)
	elif overloaded:
		characteristics = OverloadRules.as_overloaded(state, card)  # It targets nothing (CR 702.96b).
	var spell: SpellAbility = spell_ability_of(characteristics)
	if spell == null:
		return mana
	var requirements: Array[TargetRequirement] = spell.targets.duplicate()
	for mode: AbilityMode in spell.modes:
		requirements.append_array(mode.targets)
	var context: MmEffectContext = MmEffectContext.new(player_id, card.id)
	for ability: MmAbility in characteristics.abilities:
		var reducing: CostReductionAbility = ability as CostReductionAbility
		if reducing != null and reducing.is_for_targets() \
				and (reducing.condition as TargetsCondition).could_be_met(state, requirements, context):
			mana = mana.reduced_by(reducing.reduction_while_met(state, card, player_id))
	return mana


## What lets [param player_id] cast [param card] from the top of their own library now
## (ADR 0054): the ID of the permanent or Emblem they control whose
## CastFromTopOfLibraryAbility allows it and is not Spent this turn, and that ability's
## place among its abilities. With several, the lowest object ID, then the lowest place.
## Empty when [param card] is not the top card of that player's library, or nothing allows
## it.
static func top_of_library_permission(state: MmGameState, player_id: int, card: MmGameObject) -> Array[int]:
	var library: MmZone = state.player(player_id).library
	if card.zone() != library or library.top() != card:
		return []
	var candidate: MmReference = MmReference.to_object(card.id)
	for source: MmGameObject in TriggerDetection.observers(state):
		if source.controller_id != player_id:
			continue
		var abilities: Array[MmAbility] = state.characteristics_of(source).abilities
		for index: int in abilities.size():
			var permission: CastFromTopOfLibraryAbility = abilities[index] as CastFromTopOfLibraryAbility
			if permission == null or source.is_permission_used_in(index, state.game_turn):
				continue
			if permission.filter == null or permission.filter.matches(state, candidate, MmEffectContext.new(player_id, source.id)):
				return [source.id, index]
	return []


## Whether [param player_id] could cast [param card] now "without paying its mana cost" as an
## effect resolves (engine ADR 0104): not a land (CR 305.9), with a target for each of its
## spell's target requirements, or a mode whose targets can be chosen (CR 700.2a), and every
## additional cost payable. Its type's timing is not checked: it is cast during a resolution,
## not at priority.
static func can_cast_without_paying(state: MmGameState, player_id: int, card: MmGameObject) -> bool:
	var characteristics: MmCharacteristics = state.characteristics_of(card)
	if characteristics.has_card_type(MmCardTypes.CardType.LAND):
		return false
	if not can_choose_targets(state, spell_ability_of(characteristics), MmEffectContext.new(player_id, card.id)):
		return false
	for cost: MmCost in additional_costs_of(characteristics):
		if not cost.can_pay(state, card, player_id):
			return false
	return true


## Whether the targets of [param spell] can be chosen in [param context]: a legal target for
## each of its target requirements (CR 601.2c), or, for a modal one, a mode whose targets can
## all be chosen (CR 700.2a). True for no spell ability, which has none to choose.
static func can_choose_targets(state: MmGameState, spell: SpellAbility, context: MmEffectContext) -> bool:
	if spell == null or not spell.is_modal():
		return spell == null or TargetRequirement.all_can_be_chosen(spell.targets, state, context)
	for mode: AbilityMode in spell.modes:
		if TargetRequirement.all_can_be_chosen(mode.targets, state, context):
			return true
	return false


## The largest X [param player_id] could pay now for [param cost], a cost with {X}, with the
## rest of it (ADR 0076), with improvise's artifacts too for a spell with [param improvises]
## (engine ADR 0099), and convoke's creatures for one with [param convokes] (engine ADR 0113).
static func most_x(state: MmGameState, player_id: int, cost: MmManaCost, improvises: bool = false,
		convokes: bool = false) -> int:
	var x: int = 0
	while ManaPayment.can_afford(state, player_id, cost.with_x(x + 1), 0, improvises, convokes):
		x += 1
	return x


## Whether a spell with [param characteristics] has improvise, so its artifacts help pay its
## mana (CR 702.126a, engine ADR 0099).
static func improvises(characteristics: MmCharacteristics) -> bool:
	return characteristics.has_ability(ImproviseAbility)


## Whether a spell with [param characteristics] has convoke, so its caster's creatures help
## pay its mana (CR 702.51a, engine ADR 0113).
static func convokes(characteristics: MmCharacteristics) -> bool:
	return characteristics.has_ability(ConvokeAbility)


## Every additional cost of a spell with [param characteristics] (CR 601.2f, 118.8) but its
## mana, in the order of its AdditionalCostAbility abilities: each one's first choice, or with
## [param other] the other choice of one that has two (engine ADR 0086's second addendum).
static func additional_costs_of(characteristics: MmCharacteristics, other: bool = false) -> Array[MmCost]:
	var costs: Array[MmCost] = []
	for ability: MmAbility in characteristics.abilities:
		var additional: AdditionalCostAbility = ability as AdditionalCostAbility
		if additional != null:
			costs.append_array(additional.costs_for(other))
	return costs


## Whether a spell with [param characteristics] has an additional cost with a choice, "[costs]
## or [the other costs]", so its card is offered a cast for each (engine ADR 0086's second
## addendum).
static func has_additional_cost_choice(characteristics: MmCharacteristics) -> bool:
	for ability: MmAbility in characteristics.abilities:
		var additional: AdditionalCostAbility = ability as AdditionalCostAbility
		if additional != null and additional.has_choice():
			return true
	return false


## Whether a spell with [param characteristics] has an optional additional cost, "you may
## [costs]" or kicker, which its other cast pays (engine ADR 0086's third addendum).
static func has_optional_additional_cost(characteristics: MmCharacteristics) -> bool:
	for ability: MmAbility in characteristics.abilities:
		var additional: AdditionalCostAbility = ability as AdditionalCostAbility
		if additional != null and additional.is_optional:
			return true
	return false


## The card's alternative cost (CR 118.9, engine ADR 0093), or null for a card without one.
static func alternative_cost_of(characteristics: MmCharacteristics) -> AlternativeCostAbility:
	return characteristics.ability_of(AlternativeCostAbility) as AlternativeCostAbility


## The card's flashback ability (CR 702.34a), its first or with [param index] its second and
## so on, or null for a card without that many.
static func flashback_of(characteristics: MmCharacteristics, index: int = 0) -> FlashbackAbility:
	var found: Array[FlashbackAbility] = flashbacks_of(characteristics)
	return found[index] if index < found.size() else null


## Each of the card's flashback abilities, in their order on it (engine ADR 0048's addendum).
static func flashbacks_of(characteristics: MmCharacteristics) -> Array[FlashbackAbility]:
	var found: Array[FlashbackAbility] = []
	for ability: MmAbility in characteristics.abilities:
		if ability is FlashbackAbility:
			found.append(ability as FlashbackAbility)
	return found


## The card's escape ability (CR 702.138a, engine ADR 0131), or null for a card without one.
static func escape_of(characteristics: MmCharacteristics) -> EscapeAbility:
	return characteristics.ability_of(EscapeAbility) as EscapeAbility


## Whether a card with [param characteristics] could be cast from its owner's graveyard by an
## ability of its own: flashback (CR 702.34a) or escape (CR 702.138a).
static func may_be_cast_from_graveyard(characteristics: MmCharacteristics) -> bool:
	return not flashbacks_of(characteristics).is_empty() or escape_of(characteristics) != null


## The costs beyond mana of casting a card with [param characteristics] from a graveyard with
## its flashback [param flashback_index], or for its escape cost when [param escaped]: empty for
## a card without that ability.
static func graveyard_costs_of(characteristics: MmCharacteristics, flashback_index: int = 0,
		escaped: bool = false) -> Array[MmCost]:
	var costs: Array[MmCost] = []
	if escaped:
		var escape: EscapeAbility = escape_of(characteristics)
		if escape != null:
			costs.append_array(escape.costs)
		return costs
	var flashback: FlashbackAbility = flashback_of(characteristics, flashback_index)
	if flashback != null:
		costs.append_array(flashback.costs)
	return costs


## The spell ability of an instant or sorcery, or of an Aura its enchant ability makes
## (CR 303.4a, ADR 0064), or null, as for a creature with no spell ability.
static func spell_ability_of(characteristics: MmCharacteristics) -> SpellAbility:
	var enchant: EnchantAbility = null
	for ability: MmAbility in characteristics.abilities:
		if ability is SpellAbility:
			return ability as SpellAbility
		if enchant == null and ability is EnchantAbility:
			enchant = ability as EnchantAbility
	return null if enchant == null else enchant.aura_spell()


func _init(state: MmGameState, player_id: int) -> void:
	_state = state
	_player_id = player_id
	_payment = ManaPaymentProgress.new(player_id)


## A copy of this procedure working on [param state], a copy of the original state.
func copy_for(state: MmGameState) -> CastProcedure:
	var copy: CastProcedure = CastProcedure.new(state, _player_id)
	copy._stack_object_id = _stack_object_id
	copy._source_object_id = _source_object_id
	copy._ability_index = _ability_index
	copy._ability = _ability
	copy._target_requirements = _target_requirements
	copy._next_target = _next_target
	copy._payment = _payment.copy()
	copy._costs = _costs
	copy._costs_before_mana = _costs_before_mana
	copy._next_cost = _next_cost
	copy._paid_cost_indexes = _paid_cost_indexes.duplicate()
	copy._exiled_for_next_cost = _exiled_for_next_cost
	copy._stage = _stage
	copy._x_cost = _x_cost
	copy._dividing = _dividing
	copy._divided_amount = _divided_amount
	return copy


func is_done() -> bool:
	return _stage == Stage.DONE


func is_stuck() -> bool:
	return _stage == Stage.STUCK


## The next choice the caster must make, or null once the procedure is done or stuck.
func next_decision() -> MmPendingDecision:
	while true:
		match _stage:
			Stage.CHOOSE_MODE:
				var decision: ChooseModeDecision = _mode_decision()
				if decision == null:
					_stage = Stage.STUCK
					return null
				if decision.modes.size() > 1:
					return decision
				_choose_modes([decision.modes[0]])  # The only mode that can be chosen needs no asking.
			Stage.CHOOSE_X:
				return ChooseXDecision.new(_player_id, _stack_object_id, most_x(_state, _player_id, _x_cost, _payment.improvises,
					_payment.convokes))
			Stage.CHOOSE_TARGETS:
				if _dividing >= 0:
					return TargetChoice.division_decision(_state, _player_id, _stack_object_id, _target_requirements,
						_dividing, _divided_amount, _effects())
				if _next_target >= _target_requirements.size():
					_fix_overloaded_amounts()
					_take_off_reductions_for_targets()
					_stage = Stage.PAY_COSTS
				else:
					# ADR 0014: an "up to" with nothing to choose is still asked, so the
					# caster may cancel rather than confirm none.
					return TargetChoice.decision_for(_state, _player_id, _stack_object_id,
						_target_requirements, _next_target, _context(), true)
			Stage.PAY_COSTS:
				var asked: MmPendingDecision = _next_cost_choice(_costs_before_mana)
				if asked != null or _stage == Stage.STUCK:
					return asked
				_stage = Stage.PAY_MANA
			Stage.PAY_MANA:
				var choosing: MmPendingDecision = _payment.choice(_state)
				if choosing != null:
					return choosing  # Engine ADR 0105: a mana ability's cost asks first.
				if _payment.is_paid():
					_stage = Stage.PAY_COSTS_AFTER_MANA
					continue
				var paying: PayManaDecision = _payment.decision(_state)
				if paying == null:
					_stage = Stage.STUCK
				return paying
			Stage.PAY_COSTS_AFTER_MANA:
				# CR 601.2g-h, engine ADR 0086: once the mana is paid, so a permanent just
				# tapped for mana may be returned.
				var asked: MmPendingDecision = _next_cost_choice(_costs.size())
				if asked != null or _stage == Stage.STUCK:
					return asked
				_finish()
				_stage = Stage.DONE
				return null
			_:
				return null
	return null


## Applies an already-validated [param answer] to [param decision].
func apply_answer(decision: MmPendingDecision, answer: Variant) -> void:
	if _payment != null and _payment.is_choosing():
		_payment.answer_choice(_state, MmPendingDecision.sorted_ids_of(answer))  # Engine ADR 0105.
		return
	if decision is ChoosePermanentsDecision or decision is ChooseObjectDecision or decision is ChooseCardsToDiscardDecision:
		var chosen: Array[int] = []
		if decision is ChooseObjectDecision:
			chosen.append((decision as ChooseObjectDecision).candidates[answer as int].id)
		else:
			chosen = MmPendingDecision.sorted_ids_of(answer)
		# CR 601.2h: costs are paid in any order; this part now, as it is chosen.
		_costs[_next_cost].pay(_state, _cost_source(), _player_id, chosen)
		if _costs[_next_cost] is SacrificePermanentsCost:
			# Engine ADR 0098: "the sacrificed creature" is found as it resolves.
			_state.perform(SacrificedForCostEvent.new(_stack_object_id, chosen))
		if _costs[_next_cost] is ExileFromGraveyardCost:
			# Engine ADR 0088's second addendum: one card at a time, each exiled as chosen.
			_exiled_for_next_cost += 1
			if _exiled_for_next_cost < (_costs[_next_cost] as ExileFromGraveyardCost).count:
				return
			_exiled_for_next_cost = 0
		_paid_cost_indexes.append(_next_cost)
		_next_cost += 1
		return
	if decision is ChooseTargetsDecision:
		TargetChoice.perform_answer(_state, decision, answer, _target_requirements)
		var to_divide: int = TargetChoice.begin_division(_state, _stack_object_id, _target_requirements, _next_target, _context())
		if to_divide >= 0:
			_dividing = _next_target
			_divided_amount = to_divide
		_next_target += 1
		return
	if decision is DivideAmongTargetsDecision:
		TargetChoice.perform_division(_state, decision as DivideAmongTargetsDecision, answer, _target_requirements)
		_dividing = -1
		return
	if decision is ChooseModeDecision:
		_choose_modes((decision as ChooseModeDecision).chosen_modes(answer))
		return
	var index: int = answer
	if decision is ChooseXDecision:
		# CR 601.2f: the spell now costs X more for each {X}.
		_state.perform(XChosenEvent.new(_stack_object_id, index))
		_payment.remaining_generic += index * _x_cost.x_count
		_stage = Stage.CHOOSE_TARGETS
	elif decision is ChooseTargetDecision:
		TargetChoice.perform_answer(_state, decision, answer, _target_requirements)
		_next_target += 1
	elif decision is PayManaDecision:
		_payment.apply_answer(_state, decision as PayManaDecision, index)
	else:
		assert(false, "Casting cannot answer %s." % decision.describe())


## CR 601.2f, engine ADR 0050's third addendum: the total cost is fixed once the targets are
## chosen, so a spell's reduction that reads them (TargetsCondition) is taken off now, as
## nothing is paid yet. An ability's costs are its own, with no such reduction.
func _take_off_reductions_for_targets() -> void:
	if _source_object_id != 0:
		return
	var spell: MmGameObject = _state.object(_stack_object_id)
	for ability: MmAbility in _state.characteristics_of(spell).abilities:
		var reducing: CostReductionAbility = ability as CostReductionAbility
		if reducing != null and reducing.is_for_targets():
			_payment.remaining_generic = maxi(0, _payment.remaining_generic - reducing.reduction(_state, spell, _player_id).generic)


## The modes that may be chosen, each with what its targets could be, or null when none
## may (CR 700.2a).
func _mode_decision() -> ChooseModeDecision:
	var spell: SpellAbility = _ability as SpellAbility
	return ChooseModeDecision.of(_state, _player_id, _stack_object_id, spell.modes, _context(), spell.most_modes)


## Records [param mode_indexes] as the modes chosen. Their targets are chosen in printed
## order, one mode's after another's (engine ADR 0046's addendum).
func _choose_modes(mode_indexes: Array[int]) -> void:
	_state.perform(ModeChosenEvent.new(_stack_object_id, mode_indexes))
	_target_requirements = []
	for mode_index: int in _state.object(_stack_object_id).chosen_modes:
		_target_requirements.append_array((_ability as SpellAbility).modes[mode_index].targets)
	_stage = Stage.CHOOSE_X if _x_cost != null else Stage.CHOOSE_TARGETS


## Engine ADR 0115's addendum: an overloaded spell divides among nothing, so what each of its
## overloaded requirements would have divided is read now, as it is cast, and each object it
## finds gets all of it.
func _fix_overloaded_amounts() -> void:
	var spell: SpellAbility = _ability as SpellAbility
	if spell == null:
		return
	var amounts: Array[int] = []
	var divides: bool = false
	for requirement: TargetRequirement in spell.overloaded_targets_for(_state.object(_stack_object_id).chosen_mode):
		divides = divides or requirement.divided != null
		amounts.append(maxi(requirement.divided.evaluate(_state, _context()), 0) if requirement.divided != null else 0)
	if divides:
		_state.perform(OverloadedAmountsEvent.new(_stack_object_id, amounts))


## The effects of the spell or ability being cast: its chosen mode's, for a modal spell.
func _effects() -> Array[MmEffect]:
	var spell: SpellAbility = _ability as SpellAbility
	if spell == null:
		return (_ability as ActivatedAbility).effects if _ability is ActivatedAbility else [] as Array[MmEffect]
	var chosen: Array[int] = _state.object(_stack_object_id).chosen_modes
	if chosen.is_empty():
		return spell.effects
	var effects: Array[MmEffect] = []
	for mode_index: int in chosen:
		effects.append_array(spell.modes[mode_index].effects)
	return effects


## The choice the next of [member _costs] before [param end] asks, or null once each has been
## asked or asks none. One that can no longer be paid makes the procedure stuck.
func _next_cost_choice(end: int) -> MmPendingDecision:
	while _next_cost < end:
		var cost: MmCost = _costs[_next_cost]
		# A cost exiling several cards was payable as a whole before its first pick; each
		# pick since has taken one of them away.
		if _exiled_for_next_cost == 0 and not cost.can_pay(_state, _cost_source(), _player_id):
			_stage = Stage.STUCK  # Something since has made it unpayable.
			return null
		var choice: MmPendingDecision = cost.choice(_state, _cost_source(), _player_id)
		if choice != null:
			if cost is ExileFromGraveyardCost:
				(choice as ChooseObjectDecision).exile_count = (cost as ExileFromGraveyardCost).count
				(choice as ChooseObjectDecision).exiled_before = _exiled_for_next_cost
			return choice
		_next_cost += 1
	return null


## What a part of the cost is paid for: the ability's source, or the spell itself.
func _cost_source() -> MmGameObject:
	return _state.object(_source_object_id if _source_object_id != 0 else _stack_object_id)


## Pays every part of the cost not yet paid, in order.
func _pay_remaining_costs() -> void:
	var nothing_chosen: Array[int] = []
	for index: int in _costs.size():
		if not _paid_cost_indexes.has(index):
			var source: MmGameObject = _cost_source()
			_costs[index].pay(_state, source, _player_id, nothing_chosen)
			if _costs[index] is SacrificeThisCost:
				# Engine ADR 0098's addendum: Heartfire Immolator's "its power" is the
				# sacrificed creature's, read as it last existed.
				_state.perform(SacrificedForCostEvent.new(_stack_object_id, [source.id] as Array[int]))
			if _costs[index] is DiscardThisCardCost and _ability is CyclingAbility:
				_perform_cycled(source)


## CR 702.29: discarding [param card] to pay a cycling cost is cycling it, which "When you
## cycle this card" waits for (engine ADR 0059's addendum). ADR 0008: the card is a new object
## in its owner's graveyard, found by its Card Identity.
func _perform_cycled(card: MmGameObject) -> void:
	for discarded: MmGameObject in _state.player(card.owner_id).graveyard.objects():
		if discarded.card_id == card.card_id:
			_state.perform(CardCycledEvent.new(_player_id, discarded.id))
			return


## CR 601.2h and 602.2b: pay the remaining, non-mana costs. The spell or ability is now
## cast or activated.
func _finish() -> void:
	var activated: ActivatedAbility = _ability as ActivatedAbility
	if activated != null:
		if activated.is_activated_only_once():
			# CR 602.5b: it has been activated, whatever becomes of it on the stack. Marked
			# before the costs are paid, since a cost may remove the source.
			_state.perform(AbilitySpentEvent.of(activated, _source_object_id, _ability_index))
		_pay_remaining_costs()
	else:
		_pay_remaining_costs()
		# CR 601.2i: the spell is now cast, which "whenever a player casts" triggers wait for.
		_state.perform(SpellCastEvent.new(_stack_object_id, _player_id))


func _context() -> MmEffectContext:
	return MmEffectContext.of_stack_object(_state.object(_stack_object_id))
