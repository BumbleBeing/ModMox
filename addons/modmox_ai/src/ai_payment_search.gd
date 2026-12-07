class_name AiPaymentSearch
extends RefCounted
## Chooses the next step of paying a mana cost by weighing every way to finish paying it
## (game ADR 0031's addendum), so that what stays untapped is worth the most. Of the ways
## to pay, it keeps, in this order: the one that spends the most pool mana, which empties
## anyway; that sacrifices the fewest sources; that leaves the most other cards castable,
## each alone, then the most castable together, by number and then by mana; that leaves the
## most activated abilities payable; that taps the fewest creatures; that leaves the most
## mana, then the most colors; and last the one the planner always took, a land before
## another source and the older before the newer (AiPaymentPlanner).
##
## It answers one step, as every Agent does, and is asked again for the next (ADR 0020).
## Each answer is the first step of the best whole payment, so the steps agree. Sources
## that are alike, as five Forests are, are weighed as one, which keeps the ways few. A
## mana ability that taps another creature too (engine ADR 0105), or that has mana in its
## cost (engine ADR 0122), is never weighed: a payment that needs one is left to the
## planner's ranking, as is any it cannot weigh.

## What choose() returns when it finds no way of paying that it can weigh.
const NO_ANSWER: int = -1
## The most ways of paying it weighs, and the most it tries to find them: counts, never
## time (A159). Past either it weighs the ways it has.
const MOST_WAYS: int = 64
const MOST_TRIES: int = 2000
## More than any object ID, to put a source's Kind before its ID in the last comparison.
const KIND_STEP: int = 1000000

var _state: MmGameState
var _decision: PayManaDecision
var _player_id: int
## Each source looked at so far, by its permanent's ID: those the payment may use, and once
## _count_what_is_left() has run, every other one too.
var _by_object: Dictionary[int, AiManaSource] = {}
## The sources the payment may use, in groups of sources that are alike, the oldest first.
var _groups: Array[Array] = []
## How many units the groups from each one on could make between them.
var _units_from: PackedInt32Array = PackedInt32Array()
## The mana the payer could make with nothing more tapped: their pool and every source.
## Empty until _count_what_is_left() has run.
var _left: AiManaSupply = AiManaSupply.new()
var _owed: AiManaDemand
## Each way of paying found: how many sources of each group it uses.
var _ways: Array[PackedInt32Array] = []
var _tries: int = 0
## For each way weighed with each land that could still be played: the way, and the mana
## that would be left.
var _candidate_ways: PackedInt32Array = PackedInt32Array()
var _candidate_lefts: Array[AiManaSupply] = []


func _init(state: MmGameState, decision: PayManaDecision) -> void:
	_state = state
	_decision = decision
	_player_id = decision.player_id


## The index of the action in [param decision] to take next, reading [param state], or
## NO_ANSWER.
static func choose(state: MmGameState, decision: PayManaDecision) -> int:
	var search: AiPaymentSearch = new(state, decision)
	return search._answer()


func _answer() -> int:
	if not _find_sources():
		return NO_ANSWER
	_owed = AiManaDemand.of_owed(_decision.remaining_generic, _decision.remaining_symbols,
		_decision.remaining_hybrid_symbols)
	_find_ways(0, PackedInt32Array(), AiManaSupply.new(), 0)
	if _ways.is_empty():
		return NO_ANSWER
	return _first_step_of(_ways[0] if _ways.size() == 1 else _best_way())


## Finds the sources the payment may use, from the actions offered, and groups them.
## Returns false if some action is one it cannot weigh.
func _find_sources() -> bool:
	var pool: Array[MmMana] = _state.player(_player_id).mana_pool()
	var paying: Array[AiManaSource] = []
	for index: int in _decision.actions.size():
		var action: MmAction = _decision.actions[index]
		var source: AiManaSource = null
		var is_weighed: bool = true
		if action is PayWithManaAction:
			var made: Array[MmMana.Type] = [pool[(action as PayWithManaAction).unit_index].type]
			source = AiManaSource.of_pool_unit(made[0])
			is_weighed = source.add_action(index, made)
		elif action is ActivateAbilityAction:
			var activate: ActivateAbilityAction = action as ActivateAbilityAction
			if AiTiming.activated_ability_of(_state, activate).mana_cost != null:
				continue  # Engine ADR 0122: a way without it is weighed, or none is.
			source = _source_of(_state.object(activate.object_id))
			if source == null:
				return false
			if source.kind == AiManaSource.Kind.TAPS_ANOTHER:
				continue
			var context: MmEffectContext = MmEffectContext.new(_player_id, activate.object_id)
			var ability: ActivatedAbility = AiTiming.activated_ability_of(_state, activate)
			is_weighed = source.add_action(index, ManaPayment.mana_made_by(_state, ability,
				context.with_chosen_mana_type(activate.mana_type)), AiPaymentPlanner.life_paid_by(ability))
		elif action is ImproviseAction:
			var artifact: MmGameObject = _state.object((action as ImproviseAction).object_id)
			source = _source_of(artifact)
			if source == null:
				source = AiManaSource.of_improviser(_state, artifact)
				_by_object[artifact.id] = source
			if source.kind == AiManaSource.Kind.TAPS_ANOTHER:
				continue
			is_weighed = source.add_improvise(index)
		elif action is ConvokeAction:
			# Engine ADR 0113: a creature tapped for convoke, as its color or generic mana.
			var convoking: ConvokeAction = action as ConvokeAction
			var creature: MmGameObject = _state.object(convoking.object_id)
			source = _source_of(creature)
			if source == null:
				source = AiManaSource.of_convoker(creature)
				_by_object[creature.id] = source
			if source.kind == AiManaSource.Kind.TAPS_ANOTHER:
				continue
			if convoking.mana_type == MmMana.NO_TYPE:
				is_weighed = source.add_improvise(index)
			else:
				var made: Array[MmMana.Type] = [convoking.mana_type as MmMana.Type]
				is_weighed = source.add_action(index, made)
		if source == null or not is_weighed:
			return false
		if source.pays_now() and not paying.has(source):
			paying.append(source)
	_group(paying)
	return not _groups.is_empty()


## The source [param object] is, looked at once, or null if it is none (AiManaSource.of_object()).
func _source_of(object: MmGameObject) -> AiManaSource:
	if not _by_object.has(object.id):
		var source: AiManaSource = AiManaSource.of_object(_state, object, _decision.tapping_source_id)
		if source == null:
			return null
		_by_object[object.id] = source
	return _by_object[object.id]


## Counts [member _left]: the pool and every source. While generic mana is owed every
## source is among the actions offered, since any mana pays it. With only colored symbols
## owed, a source whose mana pays none of them is not offered, and the board is read for those.
func _count_what_is_left() -> void:
	for unit: MmMana in _state.player(_player_id).mana_pool():
		_left.add(AiManaSupply.set_of(unit.type), 1)
	if _decision.remaining_generic == 0:
		for object: MmGameObject in ManaPayment.sorted_sources_of(_state, _player_id):
			_source_of(object)
	for object_id: int in _by_object:
		var source: AiManaSource = _by_object[object_id]
		_left.add(source.left_types, source.left_units)


## Puts [param paying] into [member _groups] by AiManaSource.key(), in the order given.
func _group(paying: Array[AiManaSource]) -> void:
	var group_of: Dictionary[String, int] = {}
	for source: AiManaSource in paying:
		var key: String = source.key()
		if not group_of.has(key):
			group_of[key] = _groups.size()
			_groups.append([])
		source.group = group_of[key]
		source.place = _groups[source.group].size()
		_groups[source.group].append(source)
	_units_from.resize(_groups.size() + 1)
	_units_from[_groups.size()] = 0
	for group: int in range(_groups.size() - 1, -1, -1):
		var first: AiManaSource = _groups[group][0]
		_units_from[group] = _units_from[group + 1] + _groups[group].size() * first.pay_units


## Finds every way to pay what is owed with the groups from [param group] on, given how
## many of each earlier group [param counts] uses and the mana those make ([param used]).
## A way pays everything and uses no source it could do without.
func _find_ways(group: int, counts: PackedInt32Array, used: AiManaSupply, sources_used: int) -> void:
	if _ways.size() >= MOST_WAYS or _tries >= MOST_TRIES:
		return
	_tries += 1
	if group == _groups.size():
		if _pays_with_none_to_spare(counts, used):
			_ways.append(counts.duplicate())
		return
	var first: AiManaSource = _groups[group][0]
	# Each source used pays at least one mana, so no way uses more sources than mana owed.
	var most: int = mini(_groups[group].size(), _owed.total - sources_used)
	for count: int in range(most, -1, -1):
		if used.total + count * first.pay_units + _units_from[group + 1] < _owed.total:
			break  # Fewer of this group could not pay it either.
		counts.append(count)
		used.add(first.pay_types, count * first.pay_units)
		_find_ways(group + 1, counts, used, sources_used + count)
		used.add(first.pay_types, -count * first.pay_units)
		counts.remove_at(counts.size() - 1)


## Whether the mana in [param used], which the sources [param counts] names make, pays what
## is owed, and would not without any one of those sources.
func _pays_with_none_to_spare(counts: PackedInt32Array, used: AiManaSupply) -> bool:
	if not _owed.is_covered_by(used):
		return false
	for group: int in counts.size():
		if counts[group] == 0:
			continue
		var first: AiManaSource = _groups[group][0]
		used.add(first.pay_types, -first.pay_units)
		var is_spare: bool = _owed.is_covered_by(used)
		used.add(first.pay_types, first.pay_units)
		if is_spare:
			return false
	return true


## The way of paying that leaves the most, by the order in this class's description.
func _best_way() -> PackedInt32Array:
	var ways: Array[int] = []
	for way: int in _ways.size():
		ways.append(way)
	ways = _best_of(ways, func(way: int) -> int: return _used_of_kind(_ways[way], AiManaSource.Kind.POOL))
	ways = _best_of(ways, func(way: int) -> int: return -_used_of_kind(_ways[way], AiManaSource.Kind.SACRIFICED))
	if ways.size() > 1:
		ways = _ways_leaving_most(ways)
	var best: int = ways[0]
	for way: int in ways:
		if _old_order_of(_ways[way]) < _old_order_of(_ways[best]):
			best = way
	return _ways[best]


## Those of [param ways] that leave the most to do with the mana left: see this class's
## description, from the cards left castable to the colors left.
func _ways_leaving_most(ways: Array[int]) -> Array[int]:
	_count_what_is_left()
	var lands: Array[Vector2i] = AiManaWants.lands_to_play(_state, _player_id)
	if lands.is_empty():
		lands.append(Vector2i.ZERO)
	var candidates: Array[int] = []
	for way: int in ways:
		for land: Vector2i in lands:
			var left: AiManaSupply = _left_after(_ways[way])
			left.add(land.x, land.y)
			candidates.append(_candidate_ways.size())
			_candidate_ways.append(way)
			_candidate_lefts.append(left)
	var spells: Array[AiManaWant] = AiManaWants.spells(_state, _player_id)
	if not spells.is_empty():
		candidates = _best_of(candidates, func(candidate: int) -> int: return _paid_for(spells, candidate))
		var cheapest_first: Array[AiManaWant] = _by_least(spells, true)
		candidates = _best_of(candidates, func(candidate: int) -> int:
			return _paid_for_together(cheapest_first, _candidate_lefts[candidate], false))
		var dearest_first: Array[AiManaWant] = _by_least(spells, false)
		candidates = _best_of(candidates, func(candidate: int) -> int:
			return _paid_for_together(dearest_first, _candidate_lefts[candidate], true))
	if candidates.size() > 1:
		var abilities: Array[AiManaWant] = AiManaWants.abilities(_state, _player_id, _decision.tapping_source_id)
		candidates = _best_of(candidates, func(candidate: int) -> int: return _paid_for(abilities, candidate))
	candidates = _best_of(candidates, func(candidate: int) -> int: return -_given_up_by(_ways[_candidate_ways[candidate]]))
	candidates = _best_of(candidates, func(candidate: int) -> int: return _candidate_lefts[candidate].total)
	candidates = _best_of(candidates, func(candidate: int) -> int: return _candidate_lefts[candidate].colors())
	candidates = _best_of(candidates, func(candidate: int) -> int: return _candidate_lefts[candidate].color_reach())
	var kept: Array[int] = []
	for candidate: int in candidates:
		if not kept.has(_candidate_ways[candidate]):
			kept.append(_candidate_ways[candidate])
	return kept


## Those of [param items] for which [param worth] is greatest, in their order. One item is
## never weighed.
func _best_of(items: Array[int], worth: Callable) -> Array[int]:
	if items.size() <= 1:
		return items
	var best: Array[int] = []
	var most: int = 0
	for item: int in items:
		var value: int = worth.call(item)
		if best.is_empty() or value > most:
			best = [item]
			most = value
		elif value == most:
			best.append(item)
	return best


## How many sources of [param kind] [param way] uses.
func _used_of_kind(way: PackedInt32Array, kind: AiManaSource.Kind) -> int:
	var count: int = 0
	for group: int in way.size():
		var first: AiManaSource = _groups[group][0]
		if first.kind == kind:
			count += way[group]
	return count


## What [param way] gives up besides mana: each creature tapped, which can no longer attack
## or block, counts a hundred, and each source with an ability that costs only {T} one.
func _given_up_by(way: PackedInt32Array) -> int:
	var given_up: int = 0
	for group: int in way.size():
		var first: AiManaSource = _groups[group][0]
		if first.kind == AiManaSource.Kind.CREATURE:
			given_up += 100 * way[group]
		if first.has_free_tap_ability:
			given_up += way[group]
	return given_up


## The mana the payer could still make once [param way] has paid.
func _left_after(way: PackedInt32Array) -> AiManaSupply:
	var left: AiManaSupply = _left.copy()
	for group: int in way.size():
		var first: AiManaSource = _groups[group][0]
		left.add(first.left_types, -way[group] * first.left_units)
	return left


## How many of [param wants], counting copies, [param candidate] leaves payable, each alone.
func _paid_for(wants: Array[AiManaWant], candidate: int) -> int:
	var count: int = 0
	for want: AiManaWant in wants:
		if _pays_for(want, candidate):
			count += want.copies
	return count


## Whether [param candidate] leaves [param want] payable. An ability whose own {T} is in
## its cost is not, once its source is tapped for mana, and its source's mana never pays
## for it (CR 107.5).
func _pays_for(want: AiManaWant, candidate: int) -> bool:
	var left: AiManaSupply = _candidate_lefts[candidate]
	var source: AiManaSource = _by_object.get(want.tapped_source_id) if want.tapped_source_id != 0 else null
	if source == null:
		return want.way_paid_by(left) != null
	var way: PackedInt32Array = _ways[_candidate_ways[candidate]]
	if source.group != -1 and way[source.group] > source.place:
		return false
	left.add(source.left_types, -source.left_units)
	var is_paid: bool = want.way_paid_by(left) != null
	left.add(source.left_types, source.left_units)
	return is_paid


## What of [param wants], taken in their order, [param left] pays for together: how many,
## or with [param by_mana] how much mana they cost. A want that does not fit is passed
## over, so the order says which are tried first.
func _paid_for_together(wants: Array[AiManaWant], left: AiManaSupply, by_mana: bool) -> int:
	var spent: AiManaDemand = null
	var worth: int = 0
	for want: AiManaWant in wants:
		for _copy: int in want.copies:
			var spent_so_far: int = 0 if spent == null else spent.total
			if spent_so_far + want.least() > left.total:
				break
			var with_want: AiManaDemand = want.way_paid_by(left, spent)
			if with_want == null:
				break
			worth += with_want.total - spent_so_far if by_mana else 1
			spent = with_want
	return worth


## [param wants] with the one that takes the least mana first, or last, ties in their order.
func _by_least(wants: Array[AiManaWant], is_cheapest_first: bool) -> Array[AiManaWant]:
	var places: Array[int] = []
	for place: int in wants.size():
		places.append(place)
	places.sort_custom(func(a: int, b: int) -> bool:
		var least_a: int = wants[a].least() if is_cheapest_first else -wants[a].least()
		var least_b: int = wants[b].least() if is_cheapest_first else -wants[b].least()
		return a < b if least_a == least_b else least_a < least_b)
	var sorted: Array[AiManaWant] = []
	for place: int in places:
		sorted.append(wants[place])
	return sorted


## What [param way] uses, as the planner has always ranked sources: each one's Kind and then
## its age, the cheapest first, so that the lesser of two lists is the way to take.
func _old_order_of(way: PackedInt32Array) -> Array[int]:
	var order: Array[int] = []
	for source: AiManaSource in _sources_of(way):
		order.append(source.kind * KIND_STEP + source.object_id)
	order.sort()
	return order


## The sources [param way] uses: the oldest of each group.
func _sources_of(way: PackedInt32Array) -> Array[AiManaSource]:
	var sources: Array[AiManaSource] = []
	for group: int in way.size():
		for place: int in way[group]:
			sources.append(_groups[group][place])
	return sources


## The index of the action to take first of [param way]: one that pays a colored symbol
## before one that pays generic mana, pool mana before a source, then by Kind and age, as
## the planner always has, and of one source's actions that make the same, the one that pays
## the least life. It never takes a step the rest of the way could not follow.
func _first_step_of(way: PackedInt32Array) -> int:
	var sources: Array[AiManaSource] = _sources_of(way)
	var rest: AiManaSupply = AiManaSupply.new()
	for source: AiManaSource in sources:
		rest.add(source.pay_types, source.pay_units)
	var best: int = NO_ANSWER
	var best_rank: Array[int] = []
	for source: AiManaSource in sources:
		rest.add(source.pay_types, -source.pay_units)
		for at: int in source.action_indexes.size():
			var paid: int = _paid_by(source.action_types[at], _decision.remaining_generic, _decision.remaining_symbols,
				_decision.remaining_hybrid_symbols)
			if paid == ManaPayment.CANNOT_PAY:
				continue
			var is_pool: bool = source.kind == AiManaSource.Kind.POOL
			var tier: int = source.kind if paid == ManaPayment.PAYS_GENERIC else (0 if is_pool else 1)
			var rank: Array[int] = [tier, source.kind, source.object_id, source.action_life[at], source.action_indexes[at]]
			if best != NO_ANSWER and not rank < best_rank:
				continue
			if _owed_after(source.action_types[at], source.pay_units).is_covered_by(rest):
				best = source.action_indexes[at]
				best_rank = rank
		rest.add(source.pay_types, source.pay_units)
	return best


## What is still owed once [param units] of mana of [param type] have each paid what the
## engine would have them pay.
func _owed_after(type: int, units: int) -> AiManaDemand:
	var generic: int = _decision.remaining_generic
	var symbols: Array[MmMana.Type] = _decision.remaining_symbols.duplicate()
	var hybrids: Array[Vector2i] = _decision.remaining_hybrid_symbols.duplicate()
	for _unit: int in units:
		var paid: int = _paid_by(type, generic, symbols, hybrids)
		if paid == ManaPayment.CANNOT_PAY:
			break  # CR 605.3a: mana that pays nothing stays in the pool.
		if paid == ManaPayment.PAYS_GENERIC:
			generic -= 1
		elif paid == ManaPayment.PAYS_HYBRID:
			hybrids.remove_at(MmManaCost.hybrid_index_in(hybrids, type as MmMana.Type))
		else:
			symbols.remove_at(paid)
	return AiManaDemand.of_owed(generic, symbols, hybrids)


## What a unit of [param type] pays of a cost still owing [param generic], [param symbols]
## and [param hybrids], as ManaPayment.symbol_paid_by() says; a unit of no type, an
## artifact tapped for improvise, pays generic mana only (engine ADR 0099).
func _paid_by(type: int, generic: int, symbols: Array[MmMana.Type], hybrids: Array[Vector2i]) -> int:
	if type == MmMana.NO_TYPE:
		return ManaPayment.PAYS_GENERIC if generic > 0 else ManaPayment.CANNOT_PAY
	return ManaPayment.symbol_paid_by(type as MmMana.Type, symbols, generic, hybrids)
