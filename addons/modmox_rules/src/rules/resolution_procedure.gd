class_name ResolutionProcedure
extends RefCounted
## CR 608.2: the top of the stack resolves. Targets are rechecked first: if every target is
## now illegal it does not resolve, and otherwise effects simply skip illegal targets. Each
## effect then performs its batches in order. Resolution stops as an effect begins for each
## choice it offers (CR 608.2d) and for any decision it asks of its own, such as a search
## (ADR 0057) or a "you may" (CR 603.5), for each step of paying a "you may pay {X}"
## (ADR 0061) or a cost said yes to, as ward's (ADR 0062), and whenever a batch is waiting for a replacement choice,
## carrying on once it is answered (A143). An effect that casts a spell begins its cast and
## stops for the turn to run it, carrying on once it is cast (engine ADR 0104). A copy of a
## spell whose controller may choose new targets for it is asked about each of its targets as
## it is put on the stack, before the next copy is made (CR 707.10c, engine ADR 0083's
## addendum). A land a batch would put onto the battlefield that may be paid for to enter
## untapped is asked about before the batch is performed (CR 614.12, ADR 0052). The spell or
## ability leaves the stack only once every effect is done.

var _state: MmGameState
var _object_id: int
var _effects: Array[MmEffect] = []
## For each of [member _effects]: where the target requirements of the mode it belongs to
## begin among the spell's (engine ADR 0046's addendum), 0 for a spell of one mode or none.
var _first_requirements: Array[int] = []
var _context: MmEffectContext
var _resolves: bool = false
var _effect_index: int = 0
var _step: int = 0
## The current effect's numbers, worked out once as it began (CR 608.2h).
var _numbers: Array[int] = []
var _is_done: bool = false
## How far whether a permanent spell enters as a copy has been asked (EntersAsCopyAbility,
## engine ADR 0052's second addendum).
enum CopyStage { UNASKED, CHOOSING, DONE }

## The creature type chosen as a permanent spell enters (CR 614.12, ADR 0052), or "".
var _chosen_creature_type: String = ""
var _copy_stage: CopyStage = CopyStage.UNASKED
## The permanent a permanent spell enters as a copy of, or 0.
var _copied_id: int = 0
## The answer to the decision the current effect asked of its own as it began, such as a
## search's (ADR 0057) or a "you may"'s, and whether it has one yet.
var _begin_answer: Variant = null
var _has_begin_answer: bool = false
## The answer to the one more decision the current effect asked once its first was answered
## (MmEffect.decision_once_answered(), engine ADR 0057's third addendum), and whether it has
## one yet.
var _later_answer: Variant = null
var _has_later_answer: bool = false
## The X still being paid for a "you may pay {X}" (ADR 0061), or the cost a yes was said
## to (ADR 0062), or null when nothing is being paid.
var _payment: ManaPaymentProgress = null
var _x_being_paid: int = MmEffectContext.NONE_PAID
## Whether [member _payment] is the cost of a yes (ADR 0062), whose answer the current effect
## is given once it is paid, rather than an X.
var _is_paying_for_yes: bool = false
## The effect begun in place of the current one once its X was paid, the one a
## MayPayXEffect wraps, or null.
var _effect_in_place: MmEffect = null
## The choice a cost said yes to asks before it is paid, such as which card to exile or which
## artifact to sacrifice, and that cost, or null while none is being chosen. It is a
## ChooseObjectDecision or a ChoosePermanentsDecision.
var _cost_choice: MmPendingDecision = null
var _cost_being_chosen: MmCost = null
## The cast the current effect began, until the turn takes it to run (engine ADR 0104), or
## null.
var _handed_off_cast: CastProcedure = null
## Each target still to be asked about of the copies just put on the stack, whose controller
## may choose new targets for them (CR 707.10c), in order: the copy's ID and the place in its
## targets.
var _new_targets: Array[Vector2i] = []
## The current effect's next batch, held until the lands in it that may be paid for to enter
## untapped have been asked about (ADR 0052), or empty; and the place in it of the next event
## to look at.
var _held_batch: Array[MmEvent] = []
var _held_index: int = 0


## Begins resolving the top of the stack.
static func begin(state: MmGameState) -> ResolutionProcedure:
	var procedure: ResolutionProcedure = ResolutionProcedure.new(state)
	var resolving: MmGameObject = state.stack.objects().back()
	procedure._object_id = resolving.id
	var specs: Array[TargetRequirement] = []
	var overloaded_specs: Array[TargetRequirement] = []
	if resolving.is_card_or_copy():
		var spell: SpellAbility = CastProcedure.spell_ability_of(state.characteristics_of(resolving))
		if spell != null and resolving.chosen_modes.size() > 1:
			# Engine ADR 0046's addendum: each chosen mode in printed order, its targets
			# numbered from 0 among its own.
			for mode_index: int in resolving.chosen_modes:
				for effect: MmEffect in spell.effects_for(mode_index):
					procedure._effects.append(effect)
					procedure._first_requirements.append(specs.size())
				specs.append_array(spell.targets_for(mode_index))
		elif spell != null:
			# ADR 0046: a modal spell does only what its chosen mode does.
			specs = spell.targets_for(resolving.chosen_mode)
			overloaded_specs = spell.overloaded_targets_for(resolving.chosen_mode)
			procedure._effects = spell.effects_for(resolving.chosen_mode)
	elif resolving.ability is TriggeredAbility:
		var triggered: TriggeredAbility = resolving.ability as TriggeredAbility
		# ADR 0046: a modal triggered ability does only what its chosen mode does.
		specs = triggered.targets_for(resolving.chosen_mode)
		procedure._effects = triggered.effects_for(resolving.chosen_mode)
	else:
		var activated: ActivatedAbility = resolving.ability as ActivatedAbility
		specs = activated.targets
		procedure._effects = activated.effects
	var checking: MmEffectContext = MmEffectContext.of_stack_object(resolving)
	var targets: Array[MmReference] = []
	var any_legal: bool = specs.is_empty()
	var any_chosen: bool = false
	for index: int in specs.size():
		var first: int = TargetRequirement.first_place(specs, index)
		for place: int in range(first, first + specs[index].place_count()):
			var chosen: MmReference = resolving.targets[place] if place < resolving.targets.size() else null
			var still_legal: bool = specs[index].is_still_legal(state, chosen, checking)
			targets.append(chosen if still_legal else null)
			any_chosen = any_chosen or chosen != null
			any_legal = any_legal or still_legal
	# CR 608.2b: only a spell or ability whose every chosen target is illegal is kept from
	# resolving. One whose "up to" requirements chose none is targeting nothing.
	any_legal = any_legal or not any_chosen
	var triggered_ability: TriggeredAbility = resolving.ability as TriggeredAbility
	if triggered_ability != null and not triggered_ability.condition_holds(state, checking):
		any_legal = false  # CR 603.4: the intervening "if" no longer holds, so it does nothing.
	if not any_legal and resolving.is_bestowed:
		# CR 702.103e, engine ADR 0089: with its target gone it ceases to be bestowed and
		# resolves as an enchantment creature spell, which targets nothing.
		state.perform(BestowEndedEvent.new(resolving.id))
		specs = []
		targets = []
		procedure._effects = []
		any_legal = true
	procedure._resolves = any_legal
	procedure._context = MmEffectContext.of_stack_object(resolving, targets, TargetRequirement.place_counts(specs))
	if not overloaded_specs.is_empty():
		# CR 702.96b, ADR 0014: what each "each" finds is fixed now, before any effect, so the
		# controller of a creature exiled by the first effect is still found by the second.
		var found: Array[MmReference] = []
		var counts: Array[int] = []
		for overloaded_spec: TargetRequirement in overloaded_specs:
			var each: Array[MmReference] = overloaded_spec.found_when_overloaded(state, checking)
			found.append_array(each)
			counts.append(each.size())
		procedure._context = procedure._context.with_overloaded(found, counts)
	return procedure


func _init(state: MmGameState) -> void:
	_state = state


## A copy of this procedure working on [param state], a copy of the original state.
func copy_for(state: MmGameState) -> ResolutionProcedure:
	var copy: ResolutionProcedure = ResolutionProcedure.new(state)
	copy._object_id = _object_id
	copy._effects = _effects  # Card data, never changed.
	copy._first_requirements = _first_requirements  # Never changed once made.
	copy._context = _context  # Never changed once made.
	copy._resolves = _resolves
	copy._effect_index = _effect_index
	copy._step = _step
	copy._numbers = _numbers.duplicate()
	copy._is_done = _is_done
	copy._chosen_creature_type = _chosen_creature_type
	copy._copy_stage = _copy_stage
	copy._copied_id = _copied_id
	copy._begin_answer = _begin_answer  # Plain data, never changed.
	copy._has_begin_answer = _has_begin_answer
	copy._later_answer = _later_answer  # Plain data, never changed.
	copy._has_later_answer = _has_later_answer
	copy._payment = null if _payment == null else _payment.copy()
	copy._x_being_paid = _x_being_paid
	copy._is_paying_for_yes = _is_paying_for_yes
	copy._effect_in_place = _effect_in_place  # Card data, never changed.
	copy._cost_choice = _cost_choice  # Never changed once made.
	copy._cost_being_chosen = _cost_being_chosen  # Card data, never changed.
	copy._handed_off_cast = null if _handed_off_cast == null else _handed_off_cast.copy_for(state)
	copy._new_targets = _new_targets.duplicate()
	copy._held_batch = _held_batch.duplicate()  # Not performed yet, so shared as a SuspendedBatch's are.
	copy._held_index = _held_index
	return copy


## The cast the current effect began, which the turn now runs, or null: next_decision()
## returned null for it without being done (engine ADR 0104).
func take_cast() -> CastProcedure:
	var handed: CastProcedure = _handed_off_cast
	_handed_off_cast = null
	return handed


## Performs the next batches until a replacement choice is needed, which it returns, or
## until the spell or ability has left the stack, when it returns null.
func next_decision() -> MmPendingDecision:
	while not _is_done:
		if _state.is_batch_suspended():
			return _state.replacement_decision()
		if not _held_batch.is_empty():
			var paying_to_enter: ChooseYesOrNoDecision = _entry_choice()
			if paying_to_enter != null:
				return paying_to_enter
			_perform_held_batch()
			continue
		if not _resolves or _effect_index >= _effects.size():
			var copying: MmPendingDecision = _copy_choice()
			if copying != null:
				return copying
			var entering: ChooseCreatureTypeDecision = _creature_type_choice()
			if entering != null:
				return entering
			_leave_stack()
			_is_done = true
			return null
		var effect: MmEffect = _current_effect()
		if _step == 0:
			if not _first_requirements.is_empty() and _context.first_requirement != _first_requirements[_effect_index]:
				_context = _context.with_first_requirement(_first_requirements[_effect_index])
			if _cost_choice != null:
				return _cost_choice
			if _payment != null:
				var paying: MmPendingDecision = _begin_paid_effect()
				if paying != null:
					return paying
				effect = _current_effect()
			# ADR 0061: what "if you do" chooses is chosen only once X is paid.
			var choice: MmPendingDecision = null if effect is MayPayXEffect else _next_choice(effect)
			if choice != null:
				return choice
			if not _has_begin_answer:
				var asked: MmPendingDecision = effect.decision_as_it_begins(_state, _context, _object_id)
				if asked is ChooseOddOrEvenDecision:
					(asked as ChooseOddOrEvenDecision).reached = _reached_by_each_parity()
				if asked != null:
					return asked
			elif not _has_later_answer:
				var asked_later: MmPendingDecision = effect.decision_once_answered(_state, _context, _begin_answer, _object_id)
				if asked_later != null:
					return asked_later
			if _has_later_answer:
				_numbers = effect.numbers_with_answers(_state, _context, _begin_answer, _later_answer)
			else:
				_numbers = effect.numbers_with_answer(_state, _context, _begin_answer) if _has_begin_answer else effect.numbers(_state, _context)
			_context = effect.with_choice_made(_context, _numbers)  # Engine ADR 0119.
			if effect.is_you_may():
				# What "If you do" reads (YouDidCondition). A cost that could not be paid,
				# or a "you may" an IfEffect did not ask, was never asked, which is no yes.
				# The parentheses matter: without them "a and b as int" casts "a and b", and
				# since YES is 0, a "you may" never asked read as yes.
				_context = _context.with_answered_yes(_has_begin_answer and (_begin_answer as int) == ChooseYesOrNoDecision.Choice.YES)
			if effect.is_unless_paid():
				# What "If they do" reads (TheyDidCondition). One who could not pay was not
				# asked (CR 118.3), so never paid.
				_context = _context.with_unless_cost_paid(_has_begin_answer
					and (_begin_answer as int) == ChooseYesOrNoDecision.Choice.YES)
			var casting: MmGameObject = effect.card_to_cast(_state, _context, _numbers)
			if casting != null:
				# Engine ADR 0104: cast at once (CR 601.2a-i) by the turn, paying no mana
				# (CR 118.9); this carries on with the effect's batches once it is cast.
				_handed_off_cast = CastProcedure.cast_spell(_state, _context.controller_id, casting, false, false, false,
					true, effect.exiles_cast_instead_of_graveyard())
				_step = 1
				return null
		var retargeting: ChooseNewTargetDecision = _new_target_choice()
		if retargeting != null:
			return retargeting
		var batch: Array[MmEvent] = effect.next_batch(_state, _context, _step, _numbers)
		if batch.is_empty():
			_effect_index += 1
			_step = 0
			_begin_answer = null
			_has_begin_answer = false
			_later_answer = null
			_has_later_answer = false
			_effect_in_place = null
			continue
		_step += 1
		_held_batch = batch  # Performed once nothing in it is left to ask about.
		_held_index = 0
	return null


func _current_effect() -> MmEffect:
	return _effects[_effect_index] if _effect_in_place == null else _effect_in_place


## Performs the batch held, and remembers what the effects after it may ask of it.
func _perform_held_batch() -> void:
	var effect: MmEffect = _current_effect()
	var batch: Array[MmEvent] = _held_batch
	_held_batch = []
	_state.perform_resumably(batch)
	if effect.remembers_moved_cards():
		_remember_moved(batch)
	_remember_sacrificed(batch)
	_remember_attached(batch)
	var copying: CopySpellEffect = effect as CopySpellEffect
	if copying != null and copying.may_choose_new_targets:
		_ask_new_targets_of(batch)


## Whether to pay for the next land the batch held puts onto the battlefield that may be paid
## for to enter untapped, or null when none is left to ask about (CR 614.12, ADR 0052). As
## for a land played, a player who can't pay isn't asked, and the land enters tapped; nor is
## anyone asked about a land put there tapped, which paying would not untap.
func _entry_choice() -> ChooseYesOrNoDecision:
	while _held_index < _held_batch.size():
		var move: ZoneChangeEvent = _held_batch[_held_index] as ZoneChangeEvent
		if move != null and move.to_zone_kind == MmZone.Kind.BATTLEFIELD and not move.tapped_on_arrival:
			var entering: MmGameObject = _state.object(move.object_id)
			var asking: AsEntersPayOrEntersTappedAbility = ReplacementRules.entry_payment_of(_state, entering)
			var payer_id: int = move.arriving_controller_id(_state)
			if asking != null and not move.entry_cost_paid and asking.cost.can_pay(_state, entering, payer_id):
				return ChooseYesOrNoDecision.as_entering(payer_id, entering.id, asking.cost, _ids_held())
		_held_index += 1
	return null


## The IDs of the objects the batch held moves.
func _ids_held() -> Array[int]:
	var ids: Array[int] = []
	for event: MmEvent in _held_batch:
		var move: ZoneChangeEvent = event as ZoneChangeEvent
		if move != null:
			ids.append(move.object_id)
	return ids


## Pays for the land asked about, on a yes, so that its move says so, and goes on to the next.
func _answer_entry_choice(asked: ChooseYesOrNoDecision, answer: int) -> void:
	if answer == ChooseYesOrNoDecision.Choice.YES:
		var nothing_chosen: Array[int] = []
		asked.entry_cost.pay(_state, _state.object(asked.entering_object_id), asked.player_id, nothing_chosen)
		var paid: ZoneChangeEvent = (_held_batch[_held_index] as ZoneChangeEvent).copy(_state)
		paid.entry_cost_paid = true
		_held_batch[_held_index] = paid
	_held_index += 1


## Queues each target of each copy [param batch] put on the stack, to be asked about
## (CR 707.10c). A place with no target stays empty: the number of targets never changes.
func _ask_new_targets_of(batch: Array[MmEvent]) -> void:
	for event: MmEvent in batch:
		var copied: SpellCopiedEvent = event as SpellCopiedEvent
		if copied == null or copied.new_object_id == 0:
			continue
		var made: MmGameObject = _state.object(copied.new_object_id)
		for place: int in made.targets.size():
			if made.targets[place] != null:
				_new_targets.append(Vector2i(made.id, place))


## The decision keeping or changing the next target still to be asked about of a copy, or
## null when none is left (CR 707.10c).
func _new_target_choice() -> ChooseNewTargetDecision:
	while not _new_targets.is_empty():
		var asking: Vector2i = _new_targets[0]
		var copy: MmGameObject = _state.object(asking.x)
		if copy != null and copy.zone() == _state.stack:
			var decision: ChooseNewTargetDecision = _new_target_decision(copy, asking.y)
			if decision != null:
				return decision
		_new_targets.pop_front()
	return null


## Keeping or changing target [param place] of [param copy]: every legal target of its
## requirement now, as its controller would choose them, but those its other places hold
## where they must differ (CR 115.3), and the target it has. Null for a place with no target.
func _new_target_decision(copy: MmGameObject, place: int) -> ChooseNewTargetDecision:
	var current: MmReference = copy.targets[place] if place < copy.targets.size() else null
	if current == null:
		return null
	var requirements: Array[TargetRequirement] = requirements_of(_state, copy)
	var index: int = 0
	while index + 1 < requirements.size() and TargetRequirement.first_place(requirements, index + 1) <= place:
		index += 1
	var requirement: TargetRequirement = requirements[index]
	var first: int = TargetRequirement.first_place(requirements, index)
	var context: MmEffectContext = MmEffectContext.new(copy.controller_id, copy.id)
	var legal: Array[MmReference] = requirement.legal_targets(_state, context).filter(func(candidate: MmReference) -> bool:
		for other: int in copy.targets.size():
			var held: MmReference = copy.targets[other]
			var same_word: bool = other >= first and other < first + requirement.place_count()
			if other != place and held != null and held.equals(candidate) and (same_word or requirement.is_other):
				return false
		return true)
	return ChooseNewTargetDecision.new(copy.controller_id, copy.id, index, place, legal, current)


## The target requirements of [param spell], a spell on the stack, in the order of its
## targets' places: its chosen mode's, or each chosen mode's in printed order (engine ADR
## 0046's addendum).
static func requirements_of(state: MmGameState, spell: MmGameObject) -> Array[TargetRequirement]:
	var requirements: Array[TargetRequirement] = []
	var ability: SpellAbility = CastProcedure.spell_ability_of(state.characteristics_of(spell))
	if ability == null:
		return requirements
	if spell.chosen_modes.size() > 1:
		for mode_index: int in spell.chosen_modes:
			requirements.append_array(ability.targets_for(mode_index))
		return requirements
	return ability.targets_for(spell.chosen_mode)


## For odd and then even: the IDs of the objects the effects after the current one would
## reach were it chosen now, in ascending order (ChooseOddOrEvenDecision.reached).
func _reached_by_each_parity() -> Array[Array]:
	var reached: Array[Array] = []
	for parity: int in ChooseOddOrEvenDecision.Choice.size():
		var context: MmEffectContext = _context.with_chosen_parity(parity)
		var ids: Array[int] = []
		for later: int in range(_effect_index + 1, _effects.size()):
			for selection: MmSelection in _effects[later].selections():
				if selection == null:
					continue
				for found: MmGameObject in selection.select_objects(_state, context):
					if not ids.has(found.id):
						ids.append(found.id)
		ids.sort()
		reached.append(ids)
	return reached


## Remembers the new objects of the cards [param batch] moved as "them" (engine ADR 0080),
## and the tokens it created (its third addendum).
# Later: a card whose move a replacement effect is still waiting to change, once one can
# change a milled card's.
func _remember_moved(batch: Array[MmEvent]) -> void:
	var ids: Array[int] = []
	for event: MmEvent in batch:
		var move: ZoneChangeEvent = event as ZoneChangeEvent
		if move != null and move.new_object_id != 0:
			ids.append(move.new_object_id)
		var created: TokenCreatedEvent = event as TokenCreatedEvent
		if created != null and created.new_object_id != 0:
			ids.append(created.new_object_id)
	_context = _context.with_moved(ids)


## Remembers the permanents [param batch] sacrificed, by the IDs they had on the
## battlefield, as "that creature" for the effects after it (engine ADR 0098).
func _remember_sacrificed(batch: Array[MmEvent]) -> void:
	var ids: Array[int] = []
	for event: MmEvent in batch:
		var move: ZoneChangeEvent = event as ZoneChangeEvent
		if move != null and move.reason == ZoneChangeEvent.Reason.SACRIFICE and move.new_object_id != 0:
			ids.append(move.object_id)
	if not ids.is_empty():
		_context = _context.with_sacrificed(ids)


## Remembers the permanents [param batch] attached, for a later "one or more Equipment
## become attached to that creature this way" (AttachedThisWayCondition, engine ADR 0088's
## eighth addendum).
func _remember_attached(batch: Array[MmEvent]) -> void:
	var ids: Array[int] = []
	for event: MmEvent in batch:
		var attached: AttachedEvent = event as AttachedEvent
		if attached != null:
			ids.append(attached.object_id)
	if not ids.is_empty():
		_context = _context.with_attached(ids)


## Applies an already-validated answer to a choice this procedure asked.
func apply_answer(decision: MmPendingDecision, answer: Variant) -> void:
	var new_target: ChooseNewTargetDecision = decision as ChooseNewTargetDecision
	if new_target != null:
		# CR 707.10c: a target kept stays as it is; a new one is chosen, so it becomes a target.
		_new_targets.pop_front()
		if (answer as int) != new_target.kept:
			_state.perform(TargetChosenEvent.new(new_target.stack_object_id, new_target.place,
				new_target.candidates[answer as int]))
		return
	var creature_type: ChooseCreatureTypeDecision = decision as ChooseCreatureTypeDecision
	if creature_type != null:
		_chosen_creature_type = creature_type.creature_types[answer as int]
		return
	var asked_copy: ChooseYesOrNoDecision = decision as ChooseYesOrNoDecision
	if asked_copy != null and asked_copy.entering_object_id != 0:
		_answer_entry_choice(asked_copy, answer as int)
		return
	if asked_copy != null and asked_copy.found_object_id != 0:
		_later_answer = answer as int  # Engine ADR 0057's third addendum: where a found card goes.
		_has_later_answer = true
		return
	if asked_copy != null and asked_copy.enters_as_copy:
		var is_yes: bool = (answer as int) == ChooseYesOrNoDecision.Choice.YES
		_copy_stage = CopyStage.CHOOSING if is_yes else CopyStage.DONE
		return
	var copied: ChooseObjectDecision = decision as ChooseObjectDecision
	if copied != null and copied.purpose == ChooseObjectDecision.Purpose.COPY:
		_copied_id = copied.candidates[answer as int].id
		_copy_stage = CopyStage.DONE
		return
	if _payment != null and _payment.is_choosing():
		_payment.answer_choice(_state, MmPendingDecision.sorted_ids_of(answer))  # Engine ADR 0105.
		return
	if _cost_choice != null and decision is ChooseCardsToDiscardDecision:
		_pay_chosen_cost(decision, answer)  # Irreverent Gremlin's "you may discard a card".
		return
	var picked: ChoosePermanentsDecision = decision as ChoosePermanentsDecision
	if picked != null and picked.choice_index != ChooseObjectDecision.NO_CHOICE_INDEX:
		# Engine ADR 0014's sixth addendum: Cloud of Faeries' "up to two lands".
		var chosen_ones: Array[MmReference] = []
		for id: int in MmPendingDecision.sorted_ids_of(answer):
			chosen_ones.append(MmReference.to_object(id))
		_context = _context.with_choices(picked.choice_index, chosen_ones)
		return
	if decision is ChooseCardsInLibraryDecision or decision is ChooseCardsToDiscardDecision \
			or decision is ChooseLookedAtCardsDecision or (picked != null and picked.is_for_effect):
		_keep_effect_answer((answer as Array).duplicate())
		return
	if decision is SurveilDecision:
		_keep_effect_answer((answer as Array).duplicate(true))  # Two lists, kept whole (ADR 0068).
		return
	if decision is ChooseColorDecision or decision is ChooseOddOrEvenDecision:
		_keep_effect_answer(answer as int)  # Engine ADR 0119.
		return
	if copied != null and copied.purpose == ChooseObjectDecision.Purpose.PUT_ONTO_BATTLEFIELD:
		_keep_effect_answer(answer as int)  # Murasa Rootgrazer's (engine ADR 0057's sixth addendum).
		return
	if decision is ChooseYesOrNoDecision:
		var asked: ChooseYesOrNoDecision = decision as ChooseYesOrNoDecision
		if asked.cost != null and (answer as int) == ChooseYesOrNoDecision.Choice.YES:
			# ADR 0062: yes is paid first, as a cast's mana is; the effect hears it once paid.
			_payment = ManaPaymentProgress.of_cost(asked.player_id, asked.cost)
			_is_paying_for_yes = true
			return
		if asked.resolution_cost != null and (answer as int) == ChooseYesOrNoDecision.Choice.YES:
			# ADR 0076: yes pays at once, for the ability's source; what "if you do" offers
			# then happens. A cost that asks a choice, such as which card to exile, asks it
			# first, for this ability (engine ADR 0088), and is paid once it is answered.
			var source: MmGameObject = _state.object(_context.source_object_id)
			var choosing: MmPendingDecision = asked.resolution_cost.choice(_state, source, asked.player_id)
			if choosing != null:
				if choosing is ChoosePermanentsDecision:
					(choosing as ChoosePermanentsDecision).stack_object_id = _object_id
				elif choosing is ChooseObjectDecision:
					(choosing as ChooseObjectDecision).stack_object_id = _object_id
				_cost_choice = choosing
				_cost_being_chosen = asked.resolution_cost
				return
			var nothing_chosen: Array[int] = []
			asked.resolution_cost.pay(_state, source, asked.player_id, nothing_chosen)
		_begin_answer = answer as int
		_has_begin_answer = true
		return
	if decision is ChooseXToPayDecision:
		var x: int = ChooseXToPayDecision.x_of(answer as int)
		if x == MmEffectContext.NONE_PAID:
			_begin_answer = answer as int  # Declined: the effect does nothing.
			_has_begin_answer = true
		else:
			_x_being_paid = x
			_payment = ManaPaymentProgress.new(decision.player_id, x)
		return
	if decision is PayManaDecision:
		_payment.apply_answer(_state, decision as PayManaDecision, answer as int)
		return
	if _cost_choice != null:  # Asked before anything else while it is set.
		_pay_chosen_cost(decision, answer)
		return
	var choice: ChooseObjectDecision = decision as ChooseObjectDecision
	assert(choice != null, "A resolution cannot answer %s." % decision.describe())
	_context = _context.with_choice(choice.choice_index, choice.candidates[answer as int])


## Keeps [param answer] to the decision the current effect asked of its own: as its first
## answer, or, once a "you may" holding it has been answered yes, as its later one (engine
## ADR 0057's fifth addendum).
func _keep_effect_answer(answer: Variant) -> void:
	if _has_begin_answer:
		_later_answer = answer
		_has_later_answer = true
	else:
		_begin_answer = answer
		_has_begin_answer = true


## Engine ADR 0088: what is chosen in [param decision] pays the cost said yes to, and "if
## you do" holds.
func _pay_chosen_cost(decision: MmPendingDecision, answer: Variant) -> void:
	var chosen: Array[int] = []
	if decision is ChoosePermanentsDecision or decision is ChooseCardsToDiscardDecision:
		chosen = MmPendingDecision.sorted_ids_of(answer)
	else:
		chosen.append((decision as ChooseObjectDecision).candidates[answer as int].id)
	_cost_being_chosen.pay(_state, _state.object(_context.source_object_id), decision.player_id, chosen)
	_cost_choice = null
	_cost_being_chosen = null
	_begin_answer = ChooseYesOrNoDecision.Choice.YES
	_has_begin_answer = true


## The next step of paying the X chosen for the current MayPayXEffect (CR 605.3a), or, once
## it is paid, null with the effect it wraps begun in its place, its context holding the X
## paid (ADR 0061). For a cost said yes to, once it is paid the current effect is given its
## yes (ADR 0062).
func _begin_paid_effect() -> MmPendingDecision:
	var choosing: MmPendingDecision = _payment.choice(_state)
	if choosing != null:
		return choosing  # Engine ADR 0105: a mana ability's cost asks first.
	if not _payment.is_paid():
		var paying: PayManaDecision = _payment.decision(_state)
		assert(paying != null, "What was offered could be paid (ManaPayment.can_afford() is exact).")
		return paying
	_payment = null
	if _is_paying_for_yes:
		_is_paying_for_yes = false
		_begin_answer = ChooseYesOrNoDecision.Choice.YES
		_has_begin_answer = true
		return null
	_context = _context.with_paid_x(_x_being_paid)
	_x_being_paid = MmEffectContext.NONE_PAID
	_effect_in_place = (_effects[_effect_index] as MayPayXEffect).effect
	return null


## The choice [param effect] still needs before it begins, or null. One with nothing to
## choose from is made at once, as nothing (CR 608.2d). An "up to" choice of several is a
## ChoosePermanentsDecision, any number up to its most, none included (engine ADR 0014's
## sixth addendum); any other is a ChooseObjectDecision.
# Later: a choice inside another Selection, such as "its controller" of a chosen creature.
func _next_choice(effect: MmEffect) -> MmPendingDecision:
	for selection: MmSelection in effect.selections():
		var chosen: ChosenSelection = selection as ChosenSelection
		if chosen == null or _context.choices.has(chosen.choice_index):
			continue
		var legal: Array[MmReference] = chosen.candidates(_state, _context)
		if legal.is_empty():
			_context = _context.with_choice(chosen.choice_index, null)
			continue
		if chosen.most > 1:
			return _up_to_choice(effect, chosen, legal)
		return ChooseObjectDecision.new(_context.controller_id, _object_id, chosen.choice_index, chosen.filter, legal)
	return null


## "Up to [most] [filter]" for [param chosen], among [param legal], as Cloud of Faeries'
## "untap up to two lands" asks it.
# Later: another effect choosing several, with its own Purpose, once a card has one.
func _up_to_choice(effect: MmEffect, chosen: ChosenSelection, legal: Array[MmReference]) -> ChoosePermanentsDecision:
	assert(effect is UntapEffect, "Only an untap chooses up to several so far.")
	var ids: Array[int] = []
	for candidate: MmReference in legal:
		ids.append(candidate.id)
	var choosing: ChoosePermanentsDecision = ChoosePermanentsDecision.new(_context.controller_id, _object_id, chosen.most, ids,
		chosen.filter)
	choosing.least = 0
	choosing.choice_index = chosen.choice_index
	choosing.purpose = ChoosePermanentsDecision.Purpose.UNTAP
	choosing.is_for_effect = true
	return choosing


## What a resolving permanent spell with an EntersAsCopyAbility asks before it enters, or
## null: whether it enters as a copy, then of which permanent (CR 707.5, engine ADR 0052's
## second addendum). Its characteristics on the stack stand for those it would have on the
## battlefield (CR 614.12). With nothing to copy, nothing is asked. It is asked before any
## creature type, so the copy's own choice would follow it.
func _copy_choice() -> MmPendingDecision:
	if not _resolves or _copy_stage == CopyStage.DONE:
		return null
	var resolving: MmGameObject = _state.object(_object_id)
	var characteristics: MmCharacteristics = _state.characteristics_of(resolving)
	if not resolving.is_card_or_copy() or not characteristics.is_permanent():
		return null
	var copying: EntersAsCopyAbility = characteristics.ability_of(EntersAsCopyAbility) as EntersAsCopyAbility
	if copying == null:
		return null
	var candidates: Array[MmReference] = copying.candidates(_state, resolving.controller_id, resolving.id)
	if candidates.is_empty():
		return null
	if _copy_stage == CopyStage.UNASKED:
		return ChooseYesOrNoDecision.as_entering_copy(resolving.controller_id, _object_id)
	var which: ChooseObjectDecision = ChooseObjectDecision.new(resolving.controller_id, _object_id,
		ChooseObjectDecision.NO_CHOICE_INDEX, copying.filter, candidates)
	which.purpose = ChooseObjectDecision.Purpose.COPY
	return which


## The creature type choice a resolving permanent spell needs before it enters, or null:
## asked once its effects are done, as it leaves the stack (CR 614.12, ADR 0052). Its
## characteristics on the stack stand for those it would have on the battlefield.
# Later: every other way onto the battlefield (ReturnToBattlefieldEffect, a flicker) asks
# too, once a card can put a permanent with this ability there that way.
func _creature_type_choice() -> ChooseCreatureTypeDecision:
	if not _resolves or _chosen_creature_type != "":
		return null
	var resolving: MmGameObject = _state.object(_object_id)
	if not resolving.is_card_or_copy():
		return null
	var characteristics: MmCharacteristics = _state.characteristics_of(resolving)
	if not characteristics.is_permanent() or not characteristics.has_ability(AsEntersChooseCreatureTypeAbility):
		return null
	return ChooseCreatureTypeDecision.new(resolving.controller_id, _object_id)


func _leave_stack() -> void:
	var resolving: MmGameObject = _state.object(_object_id)
	if resolving.is_card_or_copy() and _resolves and _state.characteristics_of(resolving).is_permanent():
		# CR 608.3: a permanent spell enters the battlefield; a copy of one, as a token
		# (CR 608.3f). Its controller is its owner
		# until control-changing effects exist (milestone 9), as CR 608.3a needs.
		var entering: ZoneChangeEvent = ZoneChangeEvent.new(resolving, _state.battlefield, MmZone.BOTTOM, ZoneChangeEvent.Reason.RESOLVED)
		# ADR 0052: the type chosen as it enters is on it as it arrives.
		entering.chosen_creature_type_on_arrival = _chosen_creature_type
		var copied: MmGameObject = _state.object(_copied_id) if _copied_id != 0 else null
		if copied != null and copied.zone() == _state.battlefield:
			# CR 707.5, engine ADR 0052's second addendum: it arrives a copy, of the copiable
			# values the copied permanent has now.
			entering.copied_values_on_arrival = _state.copiable_values_of(copied)
			var made_from: MmCardDefinition = _state.copied_from(copied)
			entering.copied_from_on_arrival = copied.definition if made_from == null else made_from
		# CR 702.103b: a bestowed Aura spell becomes a bestowed Aura.
		entering.is_bestowed = resolving.is_bestowed
		# CR 303.4a, ADR 0064: an Aura spell enters attached to its target, still legal,
		# since it resolved.
		if _state.characteristics_of(resolving).has_ability(EnchantAbility) and not _context.targets.is_empty() \
				and _context.targets[0] != null and _context.targets[0].is_object():
			entering.attached_to_on_arrival = _context.targets[0].id
		_state.perform(entering)
	elif resolving.is_card() and _resolves and resolving.is_adventure_spell:
		# CR 715.3d: an Adventure that resolves is exiled instead, on an adventure.
		var away: ZoneChangeEvent = ZoneChangeEvent.new(resolving, _state.exile, MmZone.BOTTOM, ZoneChangeEvent.Reason.RESOLVED)
		away.exiled_on_adventure = true
		_state.perform(away)
	elif resolving.is_card_or_copy():
		# CR 608.2n: an instant or sorcery goes to its owner's graveyard; a copy of one
		# then ceases to exist (CR 704.5e).
		var reason: ZoneChangeEvent.Reason = ZoneChangeEvent.Reason.RESOLVED if _resolves else ZoneChangeEvent.Reason.DID_NOT_RESOLVE
		_state.perform(ZoneChangeEvent.new(resolving, _state.graveyard_from_stack(resolving), MmZone.BOTTOM, reason))
	else:
		_state.perform(AbilityLeftStackEvent.new(resolving.id, _resolves))
