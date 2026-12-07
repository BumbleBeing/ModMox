class_name ManaPayment
extends RefCounted
## Rules for paying mana costs: which symbol a unit of mana pays, and whether a cost can be
## paid at all from a player's pool plus their available mana abilities.

## What symbol_paid_by() returns when the mana pays generic mana.
const PAYS_GENERIC: int = -2
## What symbol_paid_by() returns when the mana cannot pay anything still owed.
const CANNOT_PAY: int = -1
## What symbol_paid_by() returns when the mana pays a hybrid symbol: the first in
## [method MmManaCost.hybrid_index_in] order with its color.
const PAYS_HYBRID: int = -3
## What a choice of can_afford() pays: anything, as a mana ability's mana does, or only the
## cost asked about, as an artifact tapped for improvise does (engine ADR 0122).
const PAYS_ANY: int = 0
const PAYS_COST_ONLY: int = 1


## The index in [param symbols] of the symbol a unit of [param type] should pay, PAYS_HYBRID,
## PAYS_GENERIC, or CANNOT_PAY. A matching plain symbol comes first, then a hybrid symbol
## of its color, then generic (ADR 0077): each of those is never worse than the next,
## because a plain symbol can be paid by one type, a hybrid symbol by two, and generic by
## any. Later: two hybrid symbols that share one color, as {B/R}{R/G} do, where the first
## is not always the one red should pay.
static func symbol_paid_by(type: MmMana.Type, symbols: Array[MmMana.Type], generic: int,
		hybrids: Array[Vector2i]) -> int:
	var index: int = symbols.find(type)
	if index != -1:
		return index
	if MmManaCost.hybrid_index_in(hybrids, type) != -1:
		return PAYS_HYBRID
	return PAYS_GENERIC if generic > 0 else CANNOT_PAY


## Whether [param player_id] could pay [param cost] right now with their pool and the mana
## abilities they could activate. Exact: each source permanent is used for at most one of
## its mana abilities, since they share the {T} cost, and mana of any color is any one color
## (ADR 0072), and a creature tapped for a mana ability's cost, as Jaspera Sentinel's, makes
## no mana of its own (engine ADR 0105). [param tapping_source_id] is the permanent whose own {T} the same cost will
## pay, or 0: it cannot tap for the mana too (pays_while_paying()). With [param improvises]
## it is the mana of a spell with improvise, which each untapped artifact the player controls
## may pay {1} of (CR 702.126a, engine ADR 0099). With [param convokes] it is the mana of a
## spell with convoke, which each untapped creature the player controls may pay one mana of,
## of a color it has or generic (CR 702.51a, engine ADR 0113). [param kept_untapped] are
## permanents another part of the cost will tap: they neither make mana nor are tapped for a
## mana ability's cost (engine ADR 0093's addendum). A mana ability with mana in its cost,
## as Prophetic Prism's "{1}, {T}: Add one mana of any color.", is paid from the mana there
## is before it, the pool's and that of the abilities activated before it, and never with
## improvise's or convoke's, which pay only [param cost] (engine ADR 0122).
static func can_afford(state: MmGameState, player_id: int, cost: MmManaCost, tapping_source_id: int = 0,
		improvises: bool = false, convokes: bool = false, kept_untapped: Array[int] = []) -> bool:
	if cost == null:
		return false
	var available: Array[MmMana.Type] = []
	for unit: MmMana in state.player(player_id).mana_pool():
		available.append(unit.type)
	# A source pays once: its mana abilities share {T}, and a Treasure's one ability also
	# sacrifices it. Later: a mana ability that could be activated twice, as one costing
	# only life could, or two that do not share {T}, either of which could let one source
	# pay twice.
	# Each choice is [the mana made, the permanent its cost taps besides its source or 0,
	# what it pays]: PAYS_ANY, PAYS_COST_ONLY for improvise's and convoke's, or the mana cost
	# of a mana ability that has one, whose choice holds every way its mana could be made.
	var choices_per_source: Array = []
	var source_ids: Array[int] = []
	var taps_another: bool = false
	for source: MmGameObject in sorted_sources_of(state, player_id):
		var choices: Array = []
		var abilities: Array[MmAbility] = state.characteristics_of(source).abilities
		for index: int in abilities.size():
			var ability: ActivatedAbility = abilities[index] as ActivatedAbility
			if ability == null or not pays_while_paying(state, source, ability, index, tapping_source_id):
				continue
			if ability.has_no_color_to_choose(state, source):
				continue  # CR 106.5: it would add no mana.
			var context: MmEffectContext = MmEffectContext.new(player_id, source.id)
			var colors: Array[MmMana.Type] = ability.mana_types_to_choose(state, source)
			var made: Array = []
			if colors.is_empty():
				made.append(mana_made_by(state, ability, context))
			for color: MmMana.Type in colors:
				made.append(mana_made_by(state, ability, context.with_chosen_mana_type(color)))
			var paid_for: MmManaCost = ability.mana_to_pay(state, source)
			if paid_for != null:
				choices.append([made, 0, paid_for])  # Engine ADR 0122: activated, if at all, last.
				continue
			var tapped_ids: Array[int] = _tapped_for_cost(state, ability, source, tapping_source_id)
			for mana: Variant in made:
				for tapped_id: int in tapped_ids:
					choices.append([mana, tapped_id, PAYS_ANY])
			taps_another = taps_another or tapped_ids != [0]
		# CR 702.126a: an untapped artifact may instead tap for improvise, which pays only
		# generic mana (engine ADR 0099).
		if improvises and is_improviser(state, source, player_id):
			choices.append([[MmMana.NO_TYPE], 0, PAYS_COST_ONLY])
		# CR 702.51a: an untapped creature may instead tap for convoke, which pays one mana of
		# a color it has, or generic mana only for one with none (engine ADR 0113).
		if convokes and is_convoker(state, source, player_id):
			for convoked: int in convoke_types_of(state, source):
				choices.append([[convoked], 0, PAYS_COST_ONLY])
		if not choices.is_empty():
			choices_per_source.append(choices)
			source_ids.append(source.id)
	var used: Dictionary[int, bool] = {}
	var tapped: Dictionary[int, bool] = {}
	for kept_id: int in kept_untapped:
		tapped[kept_id] = true  # Counted as tapped already, it is passed over as a source too.
	return _covers_with_choices(available, [], [], choices_per_source, source_ids, 0, cost, used, tapped, taps_another)


## The permanents [param ability]'s cost may tap besides [param source] (engine ADR 0105),
## never the permanent [param tapping_source_id] whose {T} the cost being paid taps, or [0]
## when its cost taps nothing else.
static func _tapped_for_cost(state: MmGameState, ability: ActivatedAbility, source: MmGameObject,
		tapping_source_id: int) -> Array[int]:
	var picking: ChoosePermanentsDecision = ability.cost_choice(state, source) as ChoosePermanentsDecision
	if picking == null:
		return [0]
	var ids: Array[int] = picking.candidate_ids.duplicate()
	ids.erase(tapping_source_id)
	return ids


## The untapped artifacts [param player_id] controls, which may each be tapped for improvise
## (CR 702.126a, engine ADR 0099), in ID order.
static func improvisers_of(state: MmGameState, player_id: int) -> Array[MmGameObject]:
	var artifacts: Array[MmGameObject] = []
	for permanent: MmGameObject in sorted_permanents_of(state, player_id):
		if is_improviser(state, permanent, player_id):
			artifacts.append(permanent)
	return artifacts


## Whether [param object] is an untapped artifact on the battlefield that [param player_id]
## controls, which may be tapped for improvise.
static func is_improviser(state: MmGameState, object: MmGameObject, player_id: int) -> bool:
	return object.zone() == state.battlefield and object.controller_id == player_id and not object.is_tapped \
		and state.characteristics_of(object).has_card_type(MmCardTypes.CardType.ARTIFACT)


## The untapped creatures [param player_id] controls, which may each be tapped for convoke
## (CR 702.51a, engine ADR 0113), in ID order.
static func convokers_of(state: MmGameState, player_id: int) -> Array[MmGameObject]:
	var creatures: Array[MmGameObject] = []
	for permanent: MmGameObject in sorted_permanents_of(state, player_id):
		if is_convoker(state, permanent, player_id):
			creatures.append(permanent)
	return creatures


## Whether [param object] is an untapped creature on the battlefield that [param player_id]
## controls, which may be tapped for convoke.
static func is_convoker(state: MmGameState, object: MmGameObject, player_id: int) -> bool:
	return object.zone() == state.battlefield and object.controller_id == player_id and not object.is_tapped \
		and state.characteristics_of(object).has_card_type(MmCardTypes.CardType.CREATURE)


## What [param creature] may pay as, tapped for convoke: a type of mana for each of its
## colors, in WUBRG order, or MmMana.NO_TYPE, generic mana only, for one with no color
## (CR 702.51a).
static func convoke_types_of(state: MmGameState, creature: MmGameObject) -> Array[int]:
	var types: Array[int] = []
	var colors: Array[MmCardTypes.CardColor] = state.characteristics_of(creature).colors
	for type: MmMana.Type in MmMana.COLORS:
		for color: MmCardTypes.CardColor in colors:
			if MmMana.of_color(color) == type:
				types.append(type)
	if types.is_empty():
		types.append(MmMana.NO_TYPE)
	return types


## The types of mana [param ability] would add, one entry per unit, with the color
## [param context] says was chosen for mana of any color (ADR 0072), which adds nothing
## when none was.
static func mana_made_by(state: MmGameState, ability: ActivatedAbility, context: MmEffectContext) -> Array[MmMana.Type]:
	var made: Array[MmMana.Type] = []
	for effect: MmEffect in ability.effects:
		var add_mana: AddManaEffect = effect as AddManaEffect
		if add_mana == null or add_mana.type_added(context, state) == MmMana.NO_TYPE:
			continue
		for _index: int in add_mana.amount.evaluate(state, context):
			made.append(add_mana.type_added(context, state) as MmMana.Type)
	return made


## Whether [param ability], number [param ability_index] of [param source], is a mana
## ability that could be activated in the middle of paying a cost (CR 605.3a): its costs
## can be paid, and no Activation Restriction forbids it. "Only as a sorcery" always does
## there, since something is on the stack (CR 602.5d). The permanent
## [param tapping_source_id], whose own {T} is part of the cost being paid, cannot pay with
## a mana ability that taps it: one {T} pays once (CR 107.5, ADR 0048). Later: other costs
## two abilities of one source cannot both be paid, as sacrificing it for mana and for the
## cost. One with mana in its cost, as Prophetic Prism's "{1}, {T}: Add one mana of any
## color.", may be, whether or not that mana can be paid (engine ADR 0122). Later: one with
## mana in its cost whose cost also asks a choice (engine ADR 0105).
static func pays_while_paying(state: MmGameState, source: MmGameObject, ability: ActivatedAbility, ability_index: int,
		tapping_source_id: int = 0) -> bool:
	if source.id == tapping_source_id and ability.has_tap_cost():
		return false
	if not ability.is_mana_ability() or not ability.works_in(state, source) or not ability.can_pay_costs(state, source):
		return false
	if ability.mana_cost != null and ability.cost_choice(state, source) != null:
		return false
	return not ability.is_sorcery_speed and not ability.is_spent_on(source, ability_index, state.game_turn) \
		and ability.is_attachment_allowed(state, source) and ability.is_condition_met(state, source, source.controller_id)


## Everything [param player_id] may activate abilities from (CR 113.6): the permanents they
## control in ID order, then their Emblems and Potions in ID order (ADR 0036), then the
## cards in their hand in ID order, then the cards in their graveyard in ID order. A card's
## abilities work in a hand or a graveyard only when they say so (ActivatedAbility.works_in(),
## ADR 0059, 0094), and each place comes after the ones before it so that no earlier action
## changes its index (ADR 0012).
static func sorted_sources_of(state: MmGameState, player_id: int) -> Array[MmGameObject]:
	var held: Array[MmGameObject] = []
	for command_object: MmGameObject in state.command.objects():
		if command_object.controller_id == player_id:
			held.append(command_object)
	var holder: MmPlayer = state.player(player_id)
	return sorted_permanents_of(state, player_id) + MmGameObject.sort_by_id(held) \
		+ MmGameObject.sort_by_id(holder.hand.objects()) + MmGameObject.sort_by_id(holder.graveyard.objects())


## The permanents [param player_id] controls, in ID order.
static func sorted_permanents_of(state: MmGameState, player_id: int) -> Array[MmGameObject]:
	var result: Array[MmGameObject] = []
	for permanent: MmGameObject in state.battlefield.objects():
		if permanent.controller_id == player_id:
			result.append(permanent)
	return MmGameObject.sort_by_id(result)


## Tries one choice per source, in order, and checks the result covers the cost. A source
## used for mana ([param used]) can't be tapped for another's cost, and one tapped for
## another's cost ([param tapped]) makes none. More mana never hurts, so every source is used
## for one of its abilities unless [param may_skip]: some source's cost taps another, and
## then leaving one untapped, for another's cost, may be what pays. [param available] is the
## mana so far, [param cost_only] what pays only [param cost], and [param paid_for] each
## mana ability with mana in its cost chosen so far, as [its ways to make mana, its cost].
static func _covers_with_choices(available: Array[MmMana.Type], cost_only: Array[MmMana.Type], paid_for: Array,
		choices_per_source: Array, source_ids: Array[int], source_index: int, cost: MmManaCost,
		used: Dictionary[int, bool], tapped: Dictionary[int, bool], may_skip: bool) -> bool:
	if source_index == choices_per_source.size():
		if paid_for.is_empty():
			return _covers(_joined(available, cost_only), cost)
		var failed: Dictionary[String, bool] = {}
		return _covers_with_paid_for(available, cost_only, paid_for, 0, cost, failed)
	var source_id: int = source_ids[source_index]
	if not tapped.has(source_id):
		for choice: Variant in choices_per_source[source_index]:
			var tapped_id: int = choice[1]
			if tapped_id != 0 and (used.has(tapped_id) or tapped.has(tapped_id)):
				continue
			var with_choice: Array[MmMana.Type] = available
			var cost_only_with_choice: Array[MmMana.Type] = cost_only
			var paid_for_with_choice: Array = paid_for
			if choice[2] is MmManaCost:
				paid_for_with_choice = paid_for + [[choice[0], choice[2]]]
			elif choice[2] == PAYS_COST_ONLY:
				cost_only_with_choice = cost_only.duplicate()
				cost_only_with_choice.append_array(choice[0])
			else:
				with_choice = available.duplicate()
				with_choice.append_array(choice[0])
			used[source_id] = true
			if tapped_id != 0:
				tapped[tapped_id] = true
			var covers: bool = _covers_with_choices(with_choice, cost_only_with_choice, paid_for_with_choice,
				choices_per_source, source_ids, source_index + 1, cost, used, tapped, may_skip)
			used.erase(source_id)
			tapped.erase(tapped_id)
			if covers:
				return true
		if not may_skip:
			return false
	return _covers_with_choices(available, cost_only, paid_for, choices_per_source, source_ids, source_index + 1, cost,
		used, tapped, may_skip)


## Whether [param available] and [param cost_only] pay [param cost] once some of the mana
## abilities with mana in their cost in [param paid_for] are activated, in any order, each
## paid from the mana there is when it is, in any way that mana could pay it, and adding one
## of its ways to make mana (engine ADR 0122). [param activated] holds a bit for each one
## activated already, and [param failed] each mana left and set of bits already tried.
static func _covers_with_paid_for(available: Array[MmMana.Type], cost_only: Array[MmMana.Type], paid_for: Array,
		activated: int, cost: MmManaCost, failed: Dictionary[String, bool]) -> bool:
	if _covers(_joined(available, cost_only), cost):
		return true
	var most_made: int = 0
	for index: int in paid_for.size():
		if (activated & (1 << index)) == 0:
			most_made += maxi(0, _most_units_of(paid_for[index][0]) - _units_of(paid_for[index][1]))
	if available.size() + cost_only.size() + most_made < _units_of(cost):
		return false
	var counted: Array[MmMana.Type] = available.duplicate()
	counted.sort()
	var key: String = "%d %s" % [activated, counted]
	if failed.has(key):
		return false
	for index: int in paid_for.size():
		if (activated & (1 << index)) != 0:
			continue
		for spent: Array[MmMana.Type] in _ways_to_pay(available, paid_for[index][1]):
			var left: Array[MmMana.Type] = available.duplicate()
			for unit: MmMana.Type in spent:
				left.erase(unit)
			for made: Variant in paid_for[index][0]:
				var after: Array[MmMana.Type] = left.duplicate()
				after.append_array(made)
				if _covers_with_paid_for(after, cost_only, paid_for, activated | (1 << index), cost, failed):
					return true
	failed[key] = true
	return false


## Each different handful of the mana in [param available] that pays [param cost] exactly,
## one unit for each of its symbols and each generic mana.
static func _ways_to_pay(available: Array[MmMana.Type], cost: MmManaCost) -> Array[Array]:
	var counts: Dictionary[int, int] = {}
	for unit: MmMana.Type in available:
		counts[unit] = counts.get(unit, 0) + 1
	var types: Array[int] = []
	types.assign(counts.keys())
	types.sort()
	var ways: Array[Array] = []
	var taken: Array[MmMana.Type] = []
	_gather_ways_to_pay(types, counts, 0, _units_of(cost), taken, cost, ways)
	return ways


## Adds to [param ways] each handful of [param left_to_take] more units, of the types from
## [param from] on, that with [param taken] pays [param cost].
static func _gather_ways_to_pay(types: Array[int], counts: Dictionary[int, int], from: int, left_to_take: int,
		taken: Array[MmMana.Type], cost: MmManaCost, ways: Array[Array]) -> void:
	if left_to_take == 0:
		if _covers(taken, cost):
			ways.append(taken.duplicate())
		return
	if from == types.size():
		return
	for take: int in range(mini(counts[types[from]], left_to_take), -1, -1):
		for _unit: int in take:
			taken.append(types[from] as MmMana.Type)
		_gather_ways_to_pay(types, counts, from + 1, left_to_take - take, taken, cost, ways)
		for _unit: int in take:
			taken.pop_back()


## [param first] and then [param second], in one new array.
static func _joined(first: Array[MmMana.Type], second: Array[MmMana.Type]) -> Array[MmMana.Type]:
	var joined: Array[MmMana.Type] = first.duplicate()
	joined.append_array(second)
	return joined


## How many units of mana pay [param cost]: one for each symbol and each generic mana.
static func _units_of(cost: MmManaCost) -> int:
	return cost.generic + cost.symbols.size() + cost.hybrid_symbols.size()


## The most units any of [param ways] to make mana makes.
static func _most_units_of(ways: Array) -> int:
	var most: int = 0
	for made: Variant in ways:
		most = maxi(most, (made as Array).size())
	return most


## Whether the mana in [param available] can pay [param cost]: every symbol by its own type,
## each hybrid symbol by either of its types, and the generic amount by whatever is left.
static func _covers(available: Array[MmMana.Type], cost: MmManaCost) -> bool:
	var left: Array[MmMana.Type] = available.duplicate()
	for symbol: MmMana.Type in cost.symbols:
		var index: int = left.find(symbol)
		if index == -1:
			return false
		left.remove_at(index)
	return _covers_hybrid(left, cost.hybrid_symbols, 0, cost.generic)


## Whether [param left] pays the hybrid symbols of [param hybrids] from [param from] on and
## then [param generic]. Exact: each hybrid symbol tries both its halves (CR 107.4e).
static func _covers_hybrid(left: Array[MmMana.Type], hybrids: Array[Vector2i], from: int, generic: int) -> bool:
	if from == hybrids.size():
		return left.size() >= generic
	for half: int in [hybrids[from].x, hybrids[from].y]:
		var index: int = left.find(half as MmMana.Type)
		if index == -1:
			continue
		var rest: Array[MmMana.Type] = left.duplicate()
		rest.remove_at(index)
		if _covers_hybrid(rest, hybrids, from + 1, generic):
			return true
	return false
