class_name TurnProcedure
extends RefCounted
## Turns, steps, priority and the stack, from the first turn on (CR 500, 117, 405, 608).

enum Stage { START_TURN, START_STEP, TURN_BASED_ACTIONS, AWAIT_DISCARD, PRIORITY, END_STEP }

var _state: MmGameState
var _stage: Stage = Stage.START_TURN
## This turn's steps, after any skipped for the whole turn.
var _steps: Array[MmTurn.Step] = []
var _step_index: int = 0
var _priority_player_id: int = MmGameState.NO_PLAYER
var _passes_in_succession: int = 0
## The spell being cast or ability being activated, while its choices are being made.
var _cast: CastProcedure = null
## The combat step's turn-based actions, while their choices are being made.
var _combat_step: CombatProcedure = null
## Pending triggers being put on the stack, while their order and targets are chosen.
var _stacking: TriggerProcedure = null
## The top of the stack resolving, while it waits for replacement choices.
var _resolution: ResolutionProcedure = null
var _needs_rewind: bool = false
## The legends kept so far in the legend rule's choices, until the state-based actions that
## wait for them are performed (CR 704.5j, ADR 0051).
var _legends_kept: Array[int] = []
## The land being played while its controller is asked whether to pay for it to enter
## untapped (ADR 0052), or 0.
var _land_entering_id: int = 0
## A mana ability activated at priority whose cost waits for a choice (engine ADR 0105) or
## for its mana to be paid (engine ADR 0122), held by a payment that owes nothing, so its
## mana goes to the pool; or null.
var _mana_payment: ManaPaymentProgress = null


func _init(state: MmGameState) -> void:
	_state = state


## A copy of this procedure working on [param state], a copy of the original state.
func copy_for(state: MmGameState) -> TurnProcedure:
	var copy: TurnProcedure = TurnProcedure.new(state)
	copy._stage = _stage
	copy._steps = _steps.duplicate()
	copy._step_index = _step_index
	copy._priority_player_id = _priority_player_id
	copy._passes_in_succession = _passes_in_succession
	copy._cast = null if _cast == null else _cast.copy_for(state)
	copy._combat_step = null if _combat_step == null else _combat_step.copy_for(state)
	copy._stacking = null if _stacking == null else _stacking.copy_for(state)
	copy._resolution = null if _resolution == null else _resolution.copy_for(state)
	copy._needs_rewind = _needs_rewind
	copy._legends_kept = _legends_kept.duplicate()
	copy._land_entering_id = _land_entering_id
	copy._mana_payment = null if _mana_payment == null else _mana_payment.copy()
	return copy


## How many lands [param player] may play in a turn as things stand in [param state] (CR
## 305.2): one, plus any from AdditionalLandPlaysAbility on permanents or Emblems they
## control, plus any granted this turn by AdditionalLandPlaysEffect.
static func land_plays_allowed(state: MmGameState, player: MmPlayer) -> int:
	var allowed: int = 1 + player.additional_land_plays_this_turn
	for source: MmGameObject in TriggerDetection.observers(state):
		if source.controller_id != player.id:
			continue
		for ability: MmAbility in state.characteristics_of(source).abilities:
			if ability is AdditionalLandPlaysAbility:
				allowed += (ability as AdditionalLandPlaysAbility).count
	return allowed


## Whether a spell is being cast, or an ability activated, right now: a mana ability too,
## while its cost's choice is asked (engine ADR 0105) or its mana paid (engine ADR 0122), so
## it can be taken back.
func is_casting() -> bool:
	return _cast != null or _mana_payment != null


## Whether the spell or ability being cast can no longer be paid for, so the engine must
## rewind it (CR 728).
func needs_rewind() -> bool:
	return _needs_rewind


## Runs every automatic step until a player must decide, and returns that decision.
## Returns null when a cast must be rewound or the encounter is over.
func next_decision() -> MmPendingDecision:
	while true:
		if _state.is_batch_suspended():
			return _state.replacement_decision()  # A143: whatever proposed it carries on after.
		if _land_entering_id != 0:
			return _entry_choice()
		if _mana_payment != null:
			var asked: MmPendingDecision = _mana_payment.choice(_state)
			if asked == null:
				asked = _mana_payment.decision(_state)
			if asked == null:
				_needs_rewind = true  # Its mana can no longer be paid.
			return asked
		if _cast != null:
			var casting: MmPendingDecision = _cast.next_decision()
			if casting != null:
				return casting
			if _cast.is_stuck():
				_needs_rewind = true
				return null
			_cast = null
			# Engine ADR 0104: a spell cast as something resolves gives no one priority; the
			# resolution carries on below. Otherwise, CR 117.3c: after casting or activating,
			# that player receives priority.
			if _resolution == null:
				_passes_in_succession = 0
				_stage = Stage.PRIORITY
		if _stacking != null:
			var stacking_decision: MmPendingDecision = _stacking.next_decision()
			if stacking_decision != null:
				return stacking_decision
			_stacking = null
			# CR 117.4: the stack changed, so every player must pass again.
			_passes_in_succession = 0
		if _combat_step != null:
			var combat_decision: MmPendingDecision = _combat_step.next_decision()
			if combat_decision != null:
				return combat_decision
			_combat_step = null
			_begin_priority_or_end_step()
		if _resolution != null:
			var resolving: MmPendingDecision = _resolution.next_decision()
			if resolving != null:
				return resolving
			var handed: CastProcedure = _resolution.take_cast()
			if handed != null:
				_cast = handed  # Engine ADR 0104: cast now; the resolution carries on once it is.
				continue
			_resolution = null
			# CR 117.3b: after resolution the active player receives priority.
			_priority_player_id = _state.active_player_id
			_passes_in_succession = 0
		match _stage:
			Stage.START_TURN:
				_start_turn()
			Stage.START_STEP:
				_state.perform(StepStartedEvent.new(_current_step()))
				_stage = Stage.TURN_BASED_ACTIONS
			Stage.TURN_BASED_ACTIONS:
				var decision: MmPendingDecision = _perform_turn_based_actions()
				if decision != null:
					_stage = Stage.AWAIT_DISCARD
					return decision
				if _combat_step == null:
					_begin_priority_or_end_step()
			Stage.AWAIT_DISCARD:
				assert(false, "The discard decision has not been answered.")
				return null
			Stage.PRIORITY:
				# CR 704.3: state-based actions are checked whenever a player would receive priority.
				var legend_choice: ChooseLegendToKeepDecision = StateBasedActions.check(_state, _legends_kept)
				if legend_choice != null:
					return legend_choice
				if _state.is_batch_suspended():
					return _state.replacement_decision()
				if _state.is_over:
					return null
				if _state.pending_triggers.is_empty():
					return PriorityDecision.new(_priority_player_id, _legal_actions(_priority_player_id))
				# CR 603.3: triggers go on the stack after state-based actions, and both are
				# checked again before the player finally receives priority.
				_stacking = TriggerProcedure.new(_state)
			Stage.END_STEP:
				_end_step()
	return null


## Applies an already-validated [param answer] to [param decision].
func apply_answer(decision: MmPendingDecision, answer: Variant) -> void:
	if _mana_payment != null:
		if _mana_payment.is_choosing():
			_mana_payment.answer_choice(_state, MmPendingDecision.sorted_ids_of(answer))  # Engine ADR 0105.
		else:
			_mana_payment.apply_answer(_state, decision as PayManaDecision, answer as int)  # Engine ADR 0122.
		_end_mana_activation_once_paid()
	elif decision is ChooseLegendToKeepDecision:
		_legends_kept.append((decision as ChooseLegendToKeepDecision).candidate_ids[answer as int])  # next_decision() carries on.
	elif decision is ChooseReplacementEffectDecision:
		_state.choose_replacement_effect(answer as int)  # next_decision() carries on from here.
	elif _land_entering_id != 0:
		_finish_playing_land(answer as int == ChooseYesOrNoDecision.Choice.YES)
	elif decision is ChooseObjectDecision and _cast != null:
		_cast.apply_answer(decision, answer)  # Engine ADR 0086: a cost's choice, such as which card to exile.
	elif decision is ChooseObjectDecision or decision is ChooseCreatureTypeDecision or decision is ChooseCardsInLibraryDecision \
			or decision is ChooseYesOrNoDecision or decision is ChooseXToPayDecision or decision is SurveilDecision \
			or decision is ChooseLookedAtCardsDecision or decision is ChooseColorDecision or decision is ChooseOddOrEvenDecision \
			or decision is ChooseNewTargetDecision:
		_resolution.apply_answer(decision, answer)
	elif (decision is PayManaDecision or decision is ChoosePermanentsDecision or decision is ChooseCardsToDiscardDecision) \
			and _cast == null and _resolution != null:
		# Paying X as it resolves (ADR 0061), a cost said yes to, such as a sacrifice (engine
		# ADR 0088), or a DiscardEffect's discard; cleanup's is below.
		_resolution.apply_answer(decision, answer)
	elif _cast != null:
		_cast.apply_answer(decision, answer)
	elif _stacking != null:
		_stacking.apply_answer(decision, answer)
	elif _combat_step != null:
		_combat_step.apply_answer(decision, answer)
	elif decision is PriorityDecision:
		var index: int = answer
		var action: MmAction = (decision as PriorityDecision).actions[index]
		if action is PassAction:
			_pass_priority()
		elif action is PlayLandAction:
			_play_land(action as PlayLandAction)
		elif action is CastSpellAction:
			var cast: CastSpellAction = action as CastSpellAction
			_cast = CastProcedure.cast_spell(_state, decision.player_id, _state.object(cast.object_id), cast.as_adventure,
				cast.is_bestowed, cast.is_for_alternative_cost, false, false, cast.is_for_other_additional_cost,
				cast.flashback_index, cast.is_overloaded, cast.is_escaped)
		elif action is ActivateAbilityAction:
			_activate(action as ActivateAbilityAction, decision.player_id)
		else:
			assert(false, "Unknown action: %s" % action.describe())
	elif decision is ChooseCardsToDiscardDecision:
		var discarding: MmPlayer = _state.player(decision.player_id)
		for id: int in answer:
			_state.perform(ZoneChangeEvent.new(_state.object(id), discarding.graveyard, MmZone.BOTTOM, ZoneChangeEvent.Reason.DISCARD))
		_remove_damage()
		_begin_priority_or_end_step()
	else:
		assert(false, "The turn procedure cannot answer %s." % decision.describe())


func _start_turn() -> void:
	var next_active_id: int = _state.starting_player_id
	# CR 500.7: an extra turn comes directly after the turn it was added in.
	var extra_turn_player_id: int = _state.next_extra_turn_player_id()
	if extra_turn_player_id != MmGameState.NO_PLAYER:
		next_active_id = extra_turn_player_id
	elif _state.game_turn > 0:
		next_active_id = _state.opponent_of(_state.active_player_id).id
	_state.perform(TurnStartedEvent.new(next_active_id, extra_turn_player_id != MmGameState.NO_PLAYER))
	_steps = MmTurn.STEPS.duplicate()
	if _state.game_turn == 1:
		# CR 103.8a: in a two-player game the starting player skips their first draw step.
		_steps.erase(MmTurn.Step.DRAW)
	_step_index = 0
	_stage = Stage.START_STEP


## Performs the current step's turn-based actions (CR 703). Returns a decision when one of
## them needs a player's choice. A combat step's actions are left to a CombatProcedure.
func _perform_turn_based_actions() -> MmPendingDecision:
	var active: MmPlayer = _state.player(_state.active_player_id)
	match _current_step():
		MmTurn.Step.UNTAP:
			# CR 502.3: the active player untaps all their permanents, but not one they
			# exerted (CR 701.43): this untap step ends its exertion instead, whether it is
			# tapped or not, and whoever controls it now.
			# Nor one that "doesn't untap during its controller's next untap step" (CR 502.3):
			# this untap step ends that instead, whether it is tapped or not. Nor one with
			# DoesntUntapAbility, every untap step it has it (ADR 0092's second addendum).
			# Asked of each before any untaps, since nothing untapping changes it.
			var held_ids: Array[int] = []
			for permanent: MmGameObject in _state.battlefield.objects():
				if permanent.controller_id == active.id and _state.characteristics_of(permanent).has_ability(DoesntUntapAbility):
					held_ids.append(permanent.id)
			for permanent: MmGameObject in _state.battlefield.objects():
				var stays_tapped: bool = held_ids.has(permanent.id)
				if permanent.exerted_by_player_id == active.id:
					_state.perform(ExertionEndsEvent.new(permanent.id))
					stays_tapped = true
				if permanent.skips_next_untap and permanent.controller_id == active.id:
					_state.perform(UntapSkippedEvent.new(permanent.id))
					stays_tapped = true
				if not stays_tapped and permanent.controller_id == active.id and permanent.is_tapped:
					_state.perform(UntapEvent.new(permanent.id))
		MmTurn.Step.DRAW:
			# Later: let this stop for a replacement choice once a card replaces draws, such
			# as Island Sanctuary (A145).
			_state.draw_cards(active.id, 1)  # CR 504.1
		MmTurn.Step.DECLARE_ATTACKERS:
			_combat_step = CombatProcedure.declare_attackers(_state)
		MmTurn.Step.DECLARE_BLOCKERS:
			_combat_step = CombatProcedure.declare_blockers(_state)
		MmTurn.Step.COMBAT_DAMAGE:
			_combat_step = CombatProcedure.combat_damage(_state)
			if _state.combat.is_first_strike_damage_step:
				# CR 510.4: the regular combat damage step follows the first-strike one.
				_steps.insert(_step_index + 1, MmTurn.Step.COMBAT_DAMAGE)
		MmTurn.Step.CLEANUP:
			var excess: int = active.cards_over_maximum_hand_size()
			if excess > 0:
				return ChooseCardsToDiscardDecision.new(active.id, excess, active.hand.object_ids())  # CR 514.1
			_remove_damage()
	return null


## CR 514.2: after any discarding, all damage marked on permanents is removed and "until end
## of turn" effects end, all at once.
func _remove_damage() -> void:
	var removals: Array[MmEvent] = []
	for permanent: MmGameObject in ManaPayment.sorted_permanents_of(_state, _state.active_player_id) \
			+ ManaPayment.sorted_permanents_of(_state, _state.opponent_of(_state.active_player_id).id):
		if permanent.damage_marked > 0 and not _state.characteristics_of(permanent).has_ability(DamageStaysAbility):
			removals.append(DamageRemovedEvent.new(permanent.id))
	# CR 514.2: "until end of turn" and "this turn" effects end at the same moment.
	var ending: bool = false
	for active: ActiveContinuousEffect in _state.continuous_effects:
		ending = ending or active.duration == CreateContinuousEffect.Duration.UNTIL_END_OF_TURN
	for active: ActiveReplacementEffect in _state.replacement_effects:
		ending = ending or active.duration == CreateContinuousEffect.Duration.UNTIL_END_OF_TURN
	if ending:
		removals.append(ContinuousEffectsEndedEvent.new(CreateContinuousEffect.Duration.UNTIL_END_OF_TURN))
	for delayed: DelayedTrigger in _state.delayed_triggers:
		if delayed.is_this_turn_only:
			removals.append(DelayedTriggerEndedEvent.new(delayed))  # Engine ADR 0103's addendum.
	if not removals.is_empty():
		_state.perform_together(removals)


func _begin_priority_or_end_step() -> void:
	var cleanup_needs_priority: bool = _current_step() == MmTurn.Step.CLEANUP \
		and (not _state.pending_triggers.is_empty() or StateBasedActions.any_apply(_state))
	if cleanup_needs_priority:
		# CR 514.3a: players get priority in this cleanup step, and another one follows.
		_steps.insert(_step_index + 1, MmTurn.Step.CLEANUP)
	if MmTurn.grants_priority(_current_step()) or cleanup_needs_priority:
		# CR 117.3a: the active player receives priority first in each step.
		_priority_player_id = _state.active_player_id
		_passes_in_succession = 0
		_stage = Stage.PRIORITY
	else:
		_stage = Stage.END_STEP


## CR 117.3d and 117.4: priority passes to the next player. Once every player has passed
## in succession, the top of the stack resolves, or the step ends if the stack is empty.
func _pass_priority() -> void:
	_passes_in_succession += 1
	if _passes_in_succession < _state.players.size():
		_priority_player_id = _state.opponent_of(_priority_player_id).id
	elif _state.stack.is_empty():
		_priority_player_id = MmGameState.NO_PLAYER
		_stage = Stage.END_STEP
	else:
		_resolution = ResolutionProcedure.begin(_state)


func _end_step() -> void:
	# CR 500.4: unspent mana empties from each pool at the end of each step and phase.
	for player: MmPlayer in _state.turn_order():
		if not player.mana_pool().is_empty():
			_state.perform(ManaEmptiedEvent.new(player.id))
	if _current_step() == MmTurn.Step.END_OF_COMBAT and _state.combat.has_declared_attackers():
		_state.perform(CombatEndedEvent.new())  # CR 511.3
	_step_index += 1
	if not _state.combat.has_declared_attackers():
		# CR 508.8: without attackers, the declare blockers and combat damage steps are skipped.
		while _step_index < _steps.size() and _current_step() in [MmTurn.Step.DECLARE_BLOCKERS, MmTurn.Step.COMBAT_DAMAGE]:
			_step_index += 1
	_stage = Stage.START_TURN if _step_index >= _steps.size() else Stage.START_STEP


func _current_step() -> MmTurn.Step:
	return _steps[_step_index]


## The actions [param player_id] may take while holding priority, in a deterministic order
## (ADR 0012): Pass, then land plays, from the hand, then from exile (engine ADR 0100), then
## from the top of the library (ADR 0054's addendum), then spells from the hand, then spells
## from the graveyard with flashback (CR 702.34a) and then with escape (CR 702.138a, engine
## ADR 0131), each card's in turn, then cards on an adventure in exile
## (CR 715.3d) and cards in exile the player may play (engine ADR 0100), then the top card
## of the library with a permission (ADR 0054), then abilities of permanents, then abilities
## of Emblems and Potions (ADR 0036), then abilities of cards in the hand, such as cycling
## (ADR 0059), each by object ID and abilities by their order on the object. A mana ability
## that adds mana of any color is offered once for each color, in WUBRG order (ADR 0072).
func _legal_actions(player_id: int) -> Array[MmAction]:
	var actions: Array[MmAction] = [PassAction.new()]
	var player: MmPlayer = _state.player(player_id)
	var hand: Array[MmGameObject] = MmGameObject.sort_by_id(player.hand.objects())
	var exiled: Array[MmGameObject] = MmGameObject.sort_by_id(_state.exile.objects())
	if _may_play_land(player):
		for card: MmGameObject in hand:
			if _state.characteristics_of(card).has_card_type(MmCardTypes.CardType.LAND):
				actions.append(PlayLandAction.new(card.id))
		# Engine ADR 0100: a land in exile its player may play, with a land play (CR 305.2).
		for card: MmGameObject in exiled:
			if card.may_be_played_by(player.id, _state.game_turn) \
					and _state.characteristics_of(card).has_card_type(MmCardTypes.CardType.LAND):
				actions.append(PlayLandAction.new(card.id))
		var top: MmGameObject = player.library.top()
		if top != null and _may_play_from_library_top(player) \
				and _state.characteristics_of(top).has_card_type(MmCardTypes.CardType.LAND):
			actions.append(PlayLandAction.new(top.id))
	for card: MmGameObject in hand:
		if _may_cast(player, card):
			actions.append(CastSpellAction.new(card.id))
		# CR 601.2b, engine ADR 0086's second addendum: "[costs] or [the other costs]" is a cast
		# for each, the other offered after the first.
		if CastProcedure.has_additional_cost_choice(_state.characteristics_of(card)) \
				and _may_cast(player, card, false, false, false, true):
			actions.append(CastSpellAction.new(card.id, false, false, false, true))
		# CR 715.3: an Adventurer card may be cast as its Adventure too, offered after it.
		if _state.characteristics_of(card).adventure != null and _may_cast(player, card, true):
			actions.append(CastSpellAction.new(card.id, true))
		# CR 702.103a, engine ADR 0089: a card with bestow may be cast bestowed too.
		if BestowRules.bestow_of(_state.characteristics_of(card)) != null and _may_cast(player, card, false, true):
			actions.append(CastSpellAction.new(card.id, false, true))
		# CR 118.9, engine ADR 0093: a card with an alternative cost may be cast for it too.
		if CastProcedure.alternative_cost_of(_state.characteristics_of(card)) != null \
				and _may_cast(player, card, false, false, true):
			actions.append(CastSpellAction.new(card.id, false, false, true))
		# CR 702.96a, engine ADR 0126: a card with overload may be cast overloaded too.
		if OverloadRules.overload_of(_state.characteristics_of(card)) != null \
				and _may_cast(player, card, false, false, false, false, 0, true):
			actions.append(CastSpellAction.new(card.id, false, false, false, false, 0, true))
	for card: MmGameObject in MmGameObject.sort_by_id(player.graveyard.objects()):
		# CR 118.9, engine ADR 0048's addendum: a cast for each of its flashbacks, in order.
		for index: int in maxi(1, CastProcedure.flashbacks_of(_state.characteristics_of(card)).size()):
			if _may_cast(player, card, false, false, false, false, index):
				actions.append(CastSpellAction.new(card.id, false, false, false, false, index))
		# CR 702.138a, engine ADR 0131: a card with escape is cast for its escape cost too, after
		# its flashbacks (CR 118.9a: one alternative cost at a time).
		if CastProcedure.escape_of(_state.characteristics_of(card)) != null \
				and _may_cast(player, card, false, false, false, false, 0, false, true):
			actions.append(CastSpellAction.new(card.id, false, false, false, false, 0, false, true))
	for card: MmGameObject in exiled:
		var may_play: bool = (card.is_on_adventure and card.owner_id == player.id) \
			or card.may_be_played_by(player.id, _state.game_turn)
		if may_play and _may_cast(player, card):
			actions.append(CastSpellAction.new(card.id))
	var top: MmGameObject = player.library.top()
	if top != null and _may_cast(player, top):
		actions.append(CastSpellAction.new(top.id))
	# CR 113.6: an Emblem's abilities work from the command zone, and so does a Potion's;
	# a card's in hand only when it says so (CR 113.6b).
	for source: MmGameObject in ManaPayment.sorted_sources_of(_state, player_id):
		var abilities: Array[MmAbility] = _state.characteristics_of(source).abilities
		for index: int in abilities.size():
			var ability: ActivatedAbility = abilities[index] as ActivatedAbility
			if ability != null and _may_activate(player, source, ability, index):
				actions.append_array(ActivateAbilityAction.each_for(source.id, index, ability, _state))
	return actions


## CR 305.2 and 505.6b: in your own main phase, with an empty stack, while you have a land
## play left this turn.
func _may_play_land(player: MmPlayer) -> bool:
	return _sorcery_timing(player) and player.lands_played_this_turn < land_plays_allowed(_state, player)


## Whether [param player] controls a PlayLandsFromTopOfLibraryAbility, so a land on top of
## their library may be played (ADR 0054's addendum).
func _may_play_from_library_top(player: MmPlayer) -> bool:
	return _controls_ability(player, PlayLandsFromTopOfLibraryAbility)


## Every ability of the permanents and Emblems [param player] controls, as they are now.
func _abilities_controlled_by(player: MmPlayer) -> Array[MmAbility]:
	var abilities: Array[MmAbility] = []
	for source: MmGameObject in TriggerDetection.observers(_state):
		if source.controller_id == player.id:
			abilities.append_array(_state.characteristics_of(source).abilities)
	return abilities


## Whether [param player] may activate [param ability] without sorcery timing although it
## says "activate only as a sorcery": an equip ability, while they control an
## InstantSpeedEquipAbility (ADR 0036).
func _lifts_sorcery_restriction(player: MmPlayer, ability: ActivatedAbility) -> bool:
	return ability is EquipAbility and _controls_ability(player, InstantSpeedEquipAbility)


## Whether a permanent or Emblem [param player] controls has an ability of [param kind].
func _controls_ability(player: MmPlayer, kind: Script) -> bool:
	for ability: MmAbility in _abilities_controlled_by(player):
		if is_instance_of(ability, kind):
			return true
	return false


## CR 307.1: "sorcery speed" means your own main phase with an empty stack.
func _sorcery_timing(player: MmPlayer) -> bool:
	var in_main_phase: bool = _current_step() in [MmTurn.Step.PRECOMBAT_MAIN, MmTurn.Step.POSTCOMBAT_MAIN]
	return player.id == _state.active_player_id and in_main_phase and _state.stack.is_empty()


## Whether [param card], in hand, in its owner's graveyard or on top of their library,
## could be cast right now from start to finish: its timing, a legal target for every
## requirement (CR 601.2c), and a cost that can be paid, any permanents it taps besides
## those its mana takes (CR 601.2g-h, engine ADR 0093's addendum). From the hand that cost is its
## mana cost; from the graveyard only a card with flashback or escape may be cast, for its
## flashback cost (CR 702.34a) or its escape cost (CR 702.138a); from the top of the library
## only with a permission not yet Spent this turn (CR 601.3, ADR 0054), for its mana cost;
## each is less any cost reduction (CR 601.2f). Any card but a land may be cast, so
## permanent spells need no special case (CR 608.3). [param as_adventure]: cast from the hand as its Adventure, with only the
## Adventure's characteristics (CR 715.3a); from exile only a card on an adventure, and only
## as the creature (CR 715.3d). [param bestowed]: cast from the hand for its bestow cost, as
## an Aura spell (CR 702.103a-b, engine ADR 0089). [param for_alternative_cost]: cast from
## the hand for its AlternativeCostAbility's cost (CR 118.9, engine ADR 0093).
## [param for_other_additional_cost]: cast from the hand paying the other choice of its
## additional cost (CR 601.2b, engine ADR 0086's second addendum). [param flashback_index]:
## from the graveyard, with which of its flashbacks (engine ADR 0048's addendum).
## [param overloaded]: cast from the hand for its overload cost, every "target" made "each",
## so it needs no target (CR 702.96a-b, engine ADR 0126). [param escaped]: cast from the
## graveyard for its escape cost instead of a flashback cost (CR 702.138a, engine ADR 0131).
func _may_cast(player: MmPlayer, card: MmGameObject, as_adventure: bool = false, bestowed: bool = false,
		for_alternative_cost: bool = false, for_other_additional_cost: bool = false, flashback_index: int = 0,
		overloaded: bool = false, escaped: bool = false) -> bool:
	var characteristics: MmCharacteristics = _state.characteristics_of(card)
	var alternative: AlternativeCostAbility = null
	if escaped and (card.zone() != player.graveyard or CastProcedure.escape_of(characteristics) == null):
		return false
	if for_other_additional_cost and (card.zone() != player.hand or not CastProcedure.has_additional_cost_choice(characteristics)):
		return false
	if for_alternative_cost:
		alternative = CastProcedure.alternative_cost_of(characteristics)
		if card.zone() != player.hand or alternative == null:
			return false
	if as_adventure:
		if card.zone() != player.hand or characteristics.adventure == null:
			return false
		characteristics = characteristics.adventure
	elif bestowed:
		if card.zone() != player.hand or BestowRules.bestow_of(characteristics) == null:
			return false
		characteristics = BestowRules.as_bestowed(_state, card)
	elif overloaded:
		if card.zone() != player.hand or OverloadRules.overload_of(characteristics) == null:
			return false
		characteristics = OverloadRules.as_overloaded(_state, card)
	if card.zone() == _state.exile and not card.is_on_adventure \
			and not card.may_be_played_by(player.id, _state.game_turn):
		return false  # Engine ADR 0100: only with a permission to play it.
	var costs: Array[MmCost] = []
	if escaped:
		costs.append_array(CastProcedure.escape_of(characteristics).costs)
	elif card.zone() == player.graveyard:
		var flashback: FlashbackAbility = CastProcedure.flashback_of(characteristics, flashback_index)
		if flashback == null or not flashback.can_be_cast_with(characteristics.mana_cost):
			return false
		costs.append_array(flashback.costs)
	elif alternative != null:
		costs.append_array(alternative.costs)
	elif not overloaded:  # The overload cost is paid instead of the mana cost (CR 118.9).
		if card.zone() == player.library and CastProcedure.top_of_library_permission(_state, player.id, card).is_empty():
			return false
		if characteristics.mana_cost == null:
			return false  # CR 118.6: a card with no mana cost cannot be cast this way.
	costs.append_array(CastProcedure.additional_costs_of(characteristics, for_other_additional_cost))
	if characteristics.has_card_type(MmCardTypes.CardType.LAND):
		return false  # CR 305.9: a land is played, never cast.
	# CR 307.1 and 702.8a: only an instant, or a card with flash, ignores sorcery timing.
	var instant_speed: bool = characteristics.has_card_type(MmCardTypes.CardType.INSTANT) \
		or characteristics.has_ability(FlashAbility)
	if not instant_speed and not _sorcery_timing(player):
		return false
	# CR 601.2c, 700.2a: a mode can't be chosen if its targets can't be.
	if not CastProcedure.can_choose_targets(_state, CastProcedure.spell_ability_of(characteristics),
			MmEffectContext.new(player.id, card.id)):
		return false
	for cost: MmCost in costs:
		if not cost.can_pay(_state, card, player.id):
			return false
	# A flashback cost with no mana in it needs none. What is paid is less any cost
	# reduction (CR 601.2f), one a target could earn included (engine ADR 0050's second
	# addendum): a target that does not earn it leaves a cost the cast may then rewind.
	var to_pay: MmManaCost = CastProcedure.least_mana_to_pay(_state, player.id, card, as_adventure, bestowed,
		for_alternative_cost, for_other_additional_cost, flashback_index, overloaded, escaped)
	if to_pay == null:
		return true
	var improvises: bool = CastProcedure.improvises(characteristics)
	var convokes: bool = CastProcedure.convokes(characteristics)
	if not ManaPayment.can_afford(_state, player.id, to_pay, 0, improvises, convokes):
		return false
	# CR 601.2g-h, engine ADR 0093's addendum: a permanent tapped for a cost can't be tapped
	# for its mana too, so the cast is offered only if both can be paid together.
	var taps: Array[TapCreaturesCost] = _taps_among(costs)
	var kept: Array[int] = []
	return taps.is_empty() or _pays_mana_beside_taps(player.id, card, to_pay, taps, 0, improvises, convokes, kept)


## Each cost of [param costs] that taps permanents, once for every permanent it taps.
static func _taps_among(costs: Array[MmCost]) -> Array[TapCreaturesCost]:
	var taps: Array[TapCreaturesCost] = []
	for cost: MmCost in costs:
		var tapping: TapCreaturesCost = cost as TapCreaturesCost
		if tapping != null:
			for _picked: int in tapping.count:
				taps.append(tapping)
	return taps


## Whether [param to_pay], for [param source] being cast or activated, can be paid with
## permanents of [param player_id]'s other than those [param taps] tap (_taps_among()) and
## the one whose {T} is part of the cost, [param tapping_source_id], or 0 without one.
## [param kept] holds the permanents chosen for the first of [param taps] so far. Every choice
## is tried, in ID order within each cost, until one leaves the mana payable
## (ManaPayment.can_afford()).
func _pays_mana_beside_taps(player_id: int, source: MmGameObject, to_pay: MmManaCost, taps: Array[TapCreaturesCost],
		tapping_source_id: int, improvises: bool, convokes: bool, kept: Array[int]) -> bool:
	if kept.size() == taps.size():
		return ManaPayment.can_afford(_state, player_id, to_pay, tapping_source_id, improvises, convokes, kept)
	var tapping: TapCreaturesCost = taps[kept.size()]
	var same_cost: bool = not kept.is_empty() and taps[kept.size() - 1] == tapping
	var after_id: int = kept[kept.size() - 1] if same_cost else 0  # Each set of one cost's picks is tried once.
	for candidate_id: int in tapping.candidates(_state, source, player_id):
		if candidate_id <= after_id or candidate_id == tapping_source_id or kept.has(candidate_id):
			continue
		kept.push_back(candidate_id)
		var pays: bool = _pays_mana_beside_taps(player_id, source, to_pay, taps, tapping_source_id, improvises, convokes, kept)
		kept.pop_back()
		if pays:
			return true
	return false


## Only where it works (CR 113.6). Mana abilities whenever their cost can be paid; other
## abilities also need a legal target for every requirement, and enough mana for any mana
## in their cost, less any reduction (CR 602.2b). An Activation Restriction can forbid either kind (CR 602.5).
func _may_activate(player: MmPlayer, source: MmGameObject, ability: ActivatedAbility, ability_index: int) -> bool:
	if not ability.works_in(_state, source):
		return false  # CR 113.6
	if ability.is_spent_on(source, ability_index, _state.game_turn):
		return false  # CR 602.5b
	if ability.is_sorcery_speed and not _sorcery_timing(player) and not _lifts_sorcery_restriction(player, ability):
		return false  # CR 602.5d
	if not ability.is_attachment_allowed(_state, source):
		return false  # CR 602.5, 702.151a
	if not ability.is_condition_met(_state, source, player.id):
		return false  # CR 602.5b
	if not ability.can_pay_costs(_state, source):
		return false
	if ability.mana_cost != null:
		if ability.is_mana_ability() and ability.cost_choice(_state, source) != null:
			return false  # Later: a mana ability with mana in its cost whose cost asks a choice too.
		var mana: MmManaCost = ability.mana_to_pay(_state, source)
		var tapping_id: int = ability.tapping_source_id(source)
		if not ManaPayment.can_afford(_state, player.id, mana, tapping_id):
			return false
		# CR 602.2b, engine ADR 0093's addendum: as for a cast, a permanent tapped for the cost
		# can't be tapped for its mana too.
		var taps: Array[TapCreaturesCost] = _taps_among(ability.costs)
		var kept: Array[int] = []
		if not taps.is_empty() and not _pays_mana_beside_taps(player.id, source, mana, taps, tapping_id, false, false, kept):
			return false
	return ability.is_mana_ability() \
		or TargetRequirement.all_can_be_chosen(ability.targets, _state, MmEffectContext.new(player.id, source.id))


## CR 305.1: the land moves straight to the battlefield. The player keeps priority, and
## taking an action means everyone must pass again before the step ends (CR 117.4). A land
## that may be paid for to enter untapped asks first, while still in the hand, if its
## controller can pay (CR 614.12, 119.4, ADR 0052); one who can't isn't asked, and it enters
## tapped.
func _play_land(action: PlayLandAction) -> void:
	var land: MmGameObject = _state.object(action.object_id)
	var asking: AsEntersPayOrEntersTappedAbility = ReplacementRules.entry_payment_of(_state, land)
	_land_entering_id = land.id
	if asking == null or not asking.cost.can_pay(_state, land, land.controller_id):
		_finish_playing_land(false)  # Otherwise next_decision() asks, and the answer finishes it.


## Moves the land being played onto the battlefield, first paying what it
## asks to enter untapped when [param pays]. The move itself never needs a replacement
## choice, so it is performed at once.
func _finish_playing_land(pays: bool) -> void:
	var land: MmGameObject = _state.object(_land_entering_id) if _land_entering_id != 0 else null
	_land_entering_id = 0
	assert(land != null, "No land is being played.")
	var move: ZoneChangeEvent = ZoneChangeEvent.new(land, _state.battlefield, MmZone.BOTTOM, ZoneChangeEvent.Reason.PLAY_LAND)
	if pays:
		ReplacementRules.entry_payment_of(_state, land).cost.pay(_state, land, land.controller_id, [])
		move.entry_cost_paid = true
	_state.perform(move)
	_passes_in_succession = 0


## Whether to pay for the land being played to enter untapped.
func _entry_choice() -> ChooseYesOrNoDecision:
	var land: MmGameObject = _state.object(_land_entering_id)
	return ChooseYesOrNoDecision.as_entering(land.controller_id, land.id,
		ReplacementRules.entry_payment_of(_state, land).cost, [land.id])


## CR 605.3: a mana ability resolves immediately without using the stack, and the player
## keeps priority. Any other ability goes on the stack (CR 602.2).
func _activate(action: ActivateAbilityAction, player_id: int) -> void:
	var source: MmGameObject = _state.object(action.object_id)
	var ability: ActivatedAbility = _state.characteristics_of(source).abilities[action.ability_index] as ActivatedAbility
	if ability.is_mana_ability():
		# Engine ADR 0105, 0122: a choice its cost asks, or its mana, is asked by next_decision().
		_mana_payment = ManaPaymentProgress.new(player_id)
		_mana_payment.activate(_state, action)
		_end_mana_activation_once_paid()
	else:
		_cast = CastProcedure.activate_ability(_state, player_id, source, action.ability_index)


## Forgets the mana ability activated at priority once its cost is paid and its mana is in
## the pool; the player keeps priority (CR 605.3a).
func _end_mana_activation_once_paid() -> void:
	if _mana_payment.is_paid():
		_mana_payment = null
		_passes_in_succession = 0
