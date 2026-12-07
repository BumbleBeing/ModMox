class_name AiManaSource
extends RefCounted
## Something its controller could pay mana with: a permanent with a mana ability, an
## artifact that may be tapped for improvise (engine ADR 0099), or a unit of mana in their
## pool. It holds what it adds to the mana left when a payment does not use it, and the
## ways the payment being made may use it. For the payment planner (AiPaymentSearch).

## What using one costs its controller, the cheapest first. The values are the tiers the
## planner has always paid in, so a tie between two ways of paying goes to the lower.
enum Kind {
	POOL = 2,
	## An artifact with nothing else to do, tapped for improvise.
	IMPROVISER = 3,
	LAND = 4,
	OTHER = 5,
	CREATURE = 6,
	## Its mana ability taps another creature too, as Jaspera Sentinel's (engine ADR 0105).
	TAPS_ANOTHER = 7,
	## Its mana ability sacrifices it, as a Treasure's. The planner's tier 8 is a mana ability
	## that pays life, which a search weighs action by action instead (action_life), and its
	## tier 9 one with mana in its cost, which a search never weighs (engine ADR 0122).
	SACRIFICED = 10,
}

## The permanent, or 0 for a unit of pool mana.
var object_id: int = 0
var kind: Kind = Kind.OTHER
## The types its mana could be if it is left untapped, as a set (AiManaSupply.set_of()), and
## how many units it would make. Nothing for a source that could make none.
var left_types: int = 0
var left_units: int = 0
## Whether it has another ability with {T} in its cost, which tapping it for mana gives up
## for the turn, and whether one of those costs no mana, so that nothing else says whether
## it is worth keeping.
var has_other_tap_ability: bool = false
var has_free_tap_ability: bool = false
## The ways the payment being made may use it: the index of each action offered for it, and
## the type of mana that action makes, MmMana.NO_TYPE for improvise.
var action_indexes: PackedInt32Array = PackedInt32Array()
var action_types: PackedInt32Array = PackedInt32Array()
## How much life each of those actions pays, as the Confluent Mod's "{T}, Pay 1 life: Add
## one mana of any color." does, so that a color one of its free actions makes is made by
## that one.
var action_life: PackedInt32Array = PackedInt32Array()
## How many units each of those actions makes.
var pay_units: int = 0
## The types those actions make between them, as a set.
var pay_types: int = 0
## Its group among the sources a search treats alike, and its place in it, or -1 while the
## payment may not use it (AiPaymentSearch).
var group: int = -1
var place: int = -1


## The source [param object] is for its controller while a cost that taps
## [param tapping_source_id] is paid, or null if it has no mana ability they could pay with
## and no other ability with {T} in its cost.
static func of_object(state: MmGameState, object: MmGameObject, tapping_source_id: int) -> AiManaSource:
	var characteristics: MmCharacteristics = state.characteristics_of(object)
	var source: AiManaSource = null
	var makes_mana: bool = false
	var is_sacrificed: bool = false
	var taps_another: bool = false
	for index: int in characteristics.abilities.size():
		var ability: ActivatedAbility = characteristics.abilities[index] as ActivatedAbility
		if ability == null:
			continue
		if source == null:
			source = new()
			source.object_id = object.id
		if not ability.is_mana_ability():
			if ability.has_tap_cost():
				source.has_other_tap_ability = true
				source.has_free_tap_ability = source.has_free_tap_ability or ability.mana_cost == null
			continue
		# Engine ADR 0122: one with mana in its cost makes no more mana than it is paid, and
		# only the planner's ranking pays with it.
		if ability.mana_cost != null or not ManaPayment.pays_while_paying(state, object, ability, index, tapping_source_id):
			continue
		makes_mana = true
		taps_another = taps_another or ability.cost_choice(state, object) != null
		for cost: MmCost in ability.costs:
			is_sacrificed = is_sacrificed or cost is SacrificeThisCost
		var units: int = 0
		var context: MmEffectContext = MmEffectContext.new(object.controller_id, object.id)
		for effect: MmEffect in ability.effects:
			var add_mana: AddManaEffect = effect as AddManaEffect
			if add_mana == null:
				continue
			var types: Array[MmMana.Type] = add_mana.possible_types(state, object)
			if types.is_empty():
				continue  # CR 106.5: no color of its own to add, so no mana.
			for type: MmMana.Type in types:
				source.left_types |= AiManaSupply.set_of(type)
			units += add_mana.amount.evaluate(state, context)
		source.left_units = maxi(source.left_units, units)
	if source == null or (not makes_mana and not source.has_other_tap_ability):
		return null
	if not makes_mana or taps_another:
		# What a mana ability that taps another creature would make depends on what is left
		# to tap, so it is never counted as mana left.
		source.left_types = 0
		source.left_units = 0
	if is_sacrificed:
		source.kind = Kind.SACRIFICED
	elif taps_another:
		source.kind = Kind.TAPS_ANOTHER
	elif characteristics.has_card_type(MmCardTypes.CardType.CREATURE):
		source.kind = Kind.CREATURE
	elif characteristics.has_card_type(MmCardTypes.CardType.LAND):
		source.kind = Kind.LAND
	return source


## The source an artifact with no ability that has {T} in its cost is, tapped for improvise.
static func of_improviser(state: MmGameState, object: MmGameObject) -> AiManaSource:
	var source: AiManaSource = new()
	source.object_id = object.id
	var is_creature: bool = state.characteristics_of(object).has_card_type(MmCardTypes.CardType.CREATURE)
	source.kind = Kind.CREATURE if is_creature else Kind.IMPROVISER
	return source


## The source a creature with no mana ability is, tapped for convoke (engine ADR 0113).
static func of_convoker(object: MmGameObject) -> AiManaSource:
	var source: AiManaSource = new()
	source.object_id = object.id
	source.kind = Kind.CREATURE
	return source


## The source a unit of [param type] in the pool is.
static func of_pool_unit(type: MmMana.Type) -> AiManaSource:
	var source: AiManaSource = new()
	source.kind = Kind.POOL
	source.left_types = AiManaSupply.set_of(type)
	source.left_units = 1
	return source


## Records that the action at [param action_index] of the payment uses this source and
## makes [param made], one entry for each unit, paying [param life] life. Returns false if
## the planner cannot weigh that: mana of two types at once, a different amount from another
## of this source's actions, or two or more mana of a color chosen among several.
func add_action(action_index: int, made: Array[MmMana.Type], life: int = 0) -> bool:
	if made.is_empty():
		return true  # ADR 0072: a color that is not one of its colors makes nothing.
	for type: MmMana.Type in made:
		if type != made[0]:
			return false
	# Later: "Add two mana of any one color", where counting each unit as any of its colors
	# would be wrong.
	if pays_now() and (made.size() != pay_units or (made.size() > 1 and made[0] != action_types[0])):
		return false
	_add(action_index, made[0], made.size(), life)
	return true


## Records that the action at [param action_index] taps this source for improvise, which
## pays {1} of generic mana. Returns false if its other actions make more than one mana.
func add_improvise(action_index: int) -> bool:
	if pays_now() and pay_units != 1:
		return false
	_add(action_index, MmMana.NO_TYPE, 1, 0)
	return true


## Whether the payment being made may use it at all.
func pays_now() -> bool:
	return not action_indexes.is_empty()


## What says whether a search may treat two sources alike: every one with the same key
## pays the same and leaves the same, so the older is used first. A source with another
## ability to give up is like no other.
func key() -> String:
	if has_other_tap_ability:
		return "object %d" % object_id
	return "%d %d %d %s %d" % [kind, left_types, left_units, action_types, pay_units]


func _add(action_index: int, type: int, units: int, life: int) -> void:
	action_indexes.append(action_index)
	action_types.append(type)
	action_life.append(life)
	pay_units = units
	pay_types |= AiManaSupply.set_of(type)
