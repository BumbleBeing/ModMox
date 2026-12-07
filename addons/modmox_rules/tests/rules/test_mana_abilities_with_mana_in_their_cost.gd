extends GutTest
## A mana ability with mana in its cost, as Prophetic Prism's "{1}, {T}: Add one mana of any
## color." (CR 605.1a, 605.3a): paying its cost is a payment of its own, made inside the one
## it pays for, and its mana goes to that one (engine ADR 0122).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const Type := MmMana.Type

var _setup: MmEncounterSetup = null


func test_one_alone_makes_no_mana() -> void:
	var engine: MmEngine = _hero_ready([_prism()], [], [_drop("Peek", 1)])
	var state: MmGameState = engine.game_state()
	var hero: int = engine.hero().id

	assert_false(ManaPayment.can_afford(state, hero, Scenario.mana_cost(1)), "Its {1} needs mana from elsewhere.")
	assert_false(ManaPayment.can_afford(state, hero, Scenario.mana_cost(0, [Type.BLUE])))
	assert_false(Scenario.offers_cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Peek")))
	assert_eq(_activations_of(engine, _named(engine, "Prism")), [] as Array[int], "Not even at priority.")


func test_another_source_pays_its_cost_and_it_turns_that_mana_into_any_color() -> void:
	var engine: MmEngine = _hero_ready([_prism()], ["Swamp"])
	var state: MmGameState = engine.game_state()
	var hero: int = engine.hero().id

	assert_true(ManaPayment.can_afford(state, hero, Scenario.mana_cost(0, [Type.BLUE])))
	assert_false(ManaPayment.can_afford(state, hero, Scenario.mana_cost(2)), "It makes no more mana than it is paid.")
	assert_false(ManaPayment.can_afford(state, hero, Scenario.mana_cost(0, [Type.BLUE, Type.BLACK])))


func test_each_one_needs_mana_of_its_own() -> void:
	var one_swamp: MmEngine = _hero_ready([_prism(), _prism()], ["Swamp"])
	var two_swamps: MmEngine = _hero_ready([_prism(), _prism()], ["Swamp", "Swamp"])

	assert_true(ManaPayment.can_afford(one_swamp.game_state(), one_swamp.hero().id, Scenario.mana_cost(0, [Type.BLUE])))
	assert_false(ManaPayment.can_afford(one_swamp.game_state(), one_swamp.hero().id,
		Scenario.mana_cost(0, [Type.BLUE, Type.GREEN])))
	assert_true(ManaPayment.can_afford(two_swamps.game_state(), two_swamps.hero().id,
		Scenario.mana_cost(0, [Type.BLUE, Type.GREEN])))


func test_a_land_pays_with_its_own_ability_or_with_the_one_that_costs_mana_but_not_both() -> void:
	var engine: MmEngine = _hero_ready([], ["Chromatic", "Mountain", "Mountain", "Mountain", "Mountain"])
	var state: MmGameState = engine.game_state()
	var hero: int = engine.hero().id
	var five: Array[Type] = [Type.WHITE, Type.BLUE, Type.BLACK, Type.RED, Type.GREEN]
	var five_and_white: Array[Type] = [Type.WHITE, Type.BLUE, Type.BLACK, Type.RED, Type.GREEN, Type.WHITE]
	var five_and_red: Array[Type] = [Type.WHITE, Type.BLUE, Type.BLACK, Type.RED, Type.GREEN, Type.RED]

	assert_true(ManaPayment.can_afford(state, hero, Scenario.mana_cost(0, five)))
	assert_false(ManaPayment.can_afford(state, hero, Scenario.mana_cost(0, five_and_white)), "Its {T} pays once.")
	assert_false(ManaPayment.can_afford(state, hero, Scenario.mana_cost(0, five_and_red)), "The Mountains paid its {4}.")


func test_two_whose_costs_only_the_other_could_pay_make_nothing_but_their_own_mana() -> void:
	var engine: MmEngine = _hero_ready([], ["Chromatic", "Chromatic"])
	var state: MmGameState = engine.game_state()
	var hero: int = engine.hero().id

	assert_true(ManaPayment.can_afford(state, hero, Scenario.mana_cost(0, [Type.WHITE, Type.WHITE])))
	assert_false(ManaPayment.can_afford(state, hero, Scenario.mana_cost(0, [Type.BLUE])),
		"Each needs four mana before it makes five.")


func test_mana_one_of_them_makes_may_pay_for_another() -> void:
	var engine: MmEngine = _hero_ready([_prism()], ["Chromatic", "Island", "Island", "Island", "Island"])
	var without_prism: MmEngine = _hero_ready([], ["Chromatic", "Island", "Island", "Island", "Island"])
	var green_green: MmManaCost = Scenario.mana_cost(0, [Type.GREEN, Type.GREEN])

	assert_true(ManaPayment.can_afford(engine.game_state(), engine.hero().id, green_green),
		"The Islands pay {4} for five colors, and one of those pays the Prism's {1} for green.")
	assert_false(ManaPayment.can_afford(without_prism.game_state(), without_prism.hero().id, green_green))


func test_an_artifact_tapped_for_improvise_pays_only_the_spell() -> void:
	var engine: MmEngine = _hero_ready([_prism(), Scenario.artifact("Bauble", [])], [])
	var state: MmGameState = engine.game_state()
	var hero: int = engine.hero().id

	assert_true(ManaPayment.can_afford(state, hero, Scenario.mana_cost(2), 0, true), "Both improvise.")
	assert_false(ManaPayment.can_afford(state, hero, Scenario.mana_cost(0, [Type.BLUE]), 0, true),
		"Improvise never pays the Prism's {1}.")


func test_the_most_x_counts_what_it_can_be_paid_with() -> void:
	var one_swamp: MmEngine = _hero_ready([_prism()], ["Swamp"])
	var two_swamps: MmEngine = _hero_ready([_prism()], ["Swamp", "Swamp"])
	var x_blue: MmManaCost = Scenario.mana_cost(0, [Type.BLUE])
	x_blue.x_count = 1

	assert_eq(CastProcedure.most_x(one_swamp.game_state(), one_swamp.hero().id, x_blue), 0)
	assert_eq(CastProcedure.most_x(two_swamps.game_state(), two_swamps.hero().id, x_blue), 1)


func test_activating_it_while_paying_asks_its_cost_and_its_mana_pays_the_spell() -> void:
	var engine: MmEngine = _hero_ready([_prism()], ["Swamp"], [_drop("Drop", 0, [Type.BLUE])])
	var prism: int = _named(engine, "Prism")
	var swamp: int = _named(engine, "Swamp")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Drop"))), "")
	assert_eq(_objects_offered(engine), [prism] as Array[int], "The Swamp's {B} pays nothing owed.")

	assert_eq(_pay_with(engine, prism, Type.BLUE), "")

	var paying: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(paying)
	assert_eq(paying.paid_for_source_id, prism)
	assert_eq([paying.remaining_generic, paying.remaining_symbols], [1, [] as Array[Type]])
	assert_eq(paying.tapping_source_id, prism)
	assert_eq(_objects_offered(engine), [swamp] as Array[int], "Its own {T} pays once.")
	assert_eq(Scenario.pay_by_tapping(engine, swamp), "")
	assert_true(engine.pending_decision() is PriorityDecision, "The Drop is cast.")
	assert_eq(engine.game_state().stack.size(), 1)
	assert_true(engine.game_state().object(prism).is_tapped)
	assert_true(engine.game_state().object(swamp).is_tapped)
	assert_eq(engine.hero().mana_pool().size(), 0)


func test_a_source_whose_tap_the_cost_being_paid_takes_pays_nothing_inside_it() -> void:
	var engine: MmEngine = _hero_ready([_prism(), _stone()], ["Swamp"])
	var prism: int = _named(engine, "Prism")
	var stone: int = _named(engine, "Stone")
	var swamp: int = _named(engine, "Swamp")
	assert_eq(engine.submit(_ability_index(engine, stone, 1)), "")
	assert_true(_objects_offered(engine).has(prism))

	assert_eq(_pay_with(engine, prism, Type.WHITE), "")

	var paying: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_eq(paying.kept_untapped_ids, [stone] as Array[int])
	assert_eq(_objects_offered(engine), [swamp] as Array[int], "The Stone's {T} pays for its own ability.")
	assert_eq(Scenario.pay_by_tapping(engine, swamp), "")
	assert_eq(engine.game_state().stack.size(), 1, "The Stone's ability is on the stack.")


func test_its_cost_is_never_paid_with_mana_a_cost_around_it_takes() -> void:
	var engine: MmEngine = _hero_ready([_prism(), _stone()], [])
	var stone: int = _named(engine, "Stone")

	assert_eq(_ability_index(engine, stone, 1), -1, "Only the Stone's own {T} could pay the Prism's {1}.")
	assert_ne(_activations_of(engine, _named(engine, "Prism")), [] as Array[int], "At priority the Stone can pay it.")


func test_one_may_pay_for_another_while_its_cost_is_paid() -> void:
	var engine: MmEngine = _hero_ready([_prism("First"), _prism("Second")], ["Swamp"], [_drop("Drop", 0, [Type.BLUE])])
	var first: int = _named(engine, "First")
	var second: int = _named(engine, "Second")
	var swamp: int = _named(engine, "Swamp")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Drop"))), "")
	assert_eq(_pay_with(engine, first, Type.BLUE), "")
	assert_eq(_objects_offered(engine), [second, swamp] as Array[int])

	assert_eq(_pay_with(engine, second, Type.RED), "")

	var paying: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_eq(paying.paid_for_source_id, second)
	assert_eq(paying.kept_untapped_ids, [first] as Array[int])
	assert_eq(_objects_offered(engine), [swamp] as Array[int])
	assert_eq(Scenario.pay_by_tapping(engine, swamp), "")
	assert_true(engine.pending_decision() is PriorityDecision, "The Second's red paid the First's {1}, and its blue the Drop.")
	assert_eq(engine.game_state().stack.size(), 1)
	assert_eq(engine.hero().mana_pool().size(), 0)


func test_at_priority_its_mana_goes_to_the_pool_and_its_activator_keeps_priority() -> void:
	var engine: MmEngine = _hero_ready([_prism()], ["Swamp"])
	var prism: int = _named(engine, "Prism")
	var swamp: int = _named(engine, "Swamp")
	assert_eq(_activations_of(engine, prism).size(), 5, "One for each color (ADR 0072).")

	assert_eq(Scenario.activate_for(engine, prism, Type.GREEN), "")

	var paying: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(paying)
	assert_eq(paying.paid_for_source_id, prism)
	assert_eq(Scenario.pay_by_tapping(engine, swamp), "")
	var priority: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_not_null(priority)
	assert_eq(priority.player_id, engine.hero().id)
	assert_eq(engine.hero().mana_pool().size(), 1)
	assert_eq(engine.hero().mana_pool()[0].type, Type.GREEN)
	assert_true(engine.game_state().object(prism).is_tapped)


func test_canceling_while_its_cost_is_paid_at_priority_takes_it_back() -> void:
	var engine: MmEngine = _hero_ready([_prism()], ["Swamp"])
	var before: String = engine.fingerprint()
	assert_eq(Scenario.activate_for(engine, _named(engine, "Prism"), Type.GREEN), "")

	assert_eq(engine.cancel_cast(), "")

	assert_eq(engine.fingerprint(), before)


func test_a_replay_of_a_log_with_one_paid_for_inside_a_payment_reproduces_the_state_exactly() -> void:
	var engine: MmEngine = _hero_ready([_prism()], ["Swamp"], [_drop("Drop", 0, [Type.BLUE])])
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Drop"))), "")
	assert_eq(_pay_with(engine, _named(engine, "Prism"), Type.BLUE), "")
	assert_eq(Scenario.pay_by_tapping(engine, _named(engine, "Swamp")), "")

	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())

	assert_eq(replayed.fingerprint(), engine.fingerprint())


## An artifact costing {0} with Prophetic Prism's "{1}, {T}: Add one mana of any color."
func _prism(card_name: String = "Prism") -> MmCardDefinition:
	return Scenario.artifact(card_name, [Scenario.activated(Scenario.mana_cost(1), [TapCost.new()], [Scenario.any_color()])])


## An artifact costing {0} with "{T}: Add {C}." and "{1}, {T}: Draw a card.", as Mind Stone has.
func _stone() -> MmCardDefinition:
	return Scenario.artifact("Stone", [Scenario.tap_for_mana(Type.COLORLESS, 1),
		Scenario.activated(Scenario.mana_cost(1), [TapCost.new()], [Scenario.draw_cards(1, Scenario.you())])])


## A land with "{T}: Add {W}." and then the Chromatic Mod's "{4}, {T}: Add {W}{U}{B}{R}{G}.",
## in the order a Plains with the Mod has them.
func _chromatic() -> MmCardDefinition:
	var land: MmCardDefinition = Scenario.mana_land("Chromatic", Type.WHITE, 1)
	var every_color: Array[MmEffect] = []
	for type: Type in MmMana.COLORS:
		every_color.append(Scenario.add_mana(type, 1))
	var abilities: Array[MmAbility] = land.abilities.duplicate()
	abilities.append(Scenario.activated(Scenario.mana_cost(4), [TapCost.new()], every_color))
	land.abilities = abilities
	return land


## A sorcery costing [param generic] and [param symbols]: "Draw a card."
func _drop(card_name: String, generic: int, symbols: Array[Type] = []) -> MmCardDefinition:
	return Scenario.sorcery(card_name, Scenario.mana_cost(generic, symbols), [], [Scenario.draw_cards(1, Scenario.you())])


## The Hero in their precombat main phase on Game Turn 3 with [param permanents] (cast for
## {0} on Game Turn 1), the lands named in [param land_names] on the battlefield, the first
## the oldest, and holding [param held]. Keeps the setup in [member _setup].
func _hero_ready(permanents: Array[MmCardDefinition], land_names: Array[String], held: Array[MmCardDefinition] = []) -> MmEngine:
	var extras: Array[MmCardDefinition] = [Scenario.free_land_fetch()]
	extras.append_array(held)
	var deck: Array[MmCardDefinition] = Scenario.copies(Scenario.vanilla("Filler"), 20)
	for card: MmCardDefinition in permanents + extras:
		deck.append_array(Scenario.copies(card, 4))
	var fetched: Dictionary[String, int] = {}
	for land_name: String in land_names:
		fetched[land_name] = fetched.get(land_name, 0) + 1
	for land_name: String in fetched:
		var land: MmCardDefinition = _chromatic() if land_name == "Chromatic" else Scenario.basic_land(land_name)
		deck.append_array(Scenario.copies(land, fetched[land_name] + 2))
	_setup = Scenario.setup_with(deck, Scenario.copies(Scenario.vanilla("Card"), 40))
	var engine: MmEngine = Scenario.find_engine(_setup, func(running: MmEngine) -> bool:
		if Scenario.play_until_step(running, 1, Step.PRECOMBAT_MAIN) != "":
			return false
		for permanent: MmCardDefinition in permanents:
			if Scenario.cast_and_resolve(running, permanent.name) != "" or Scenario.resolve_stack(running) != "":
				return false
		if Scenario.play_until_step(running, 3, Step.PRECOMBAT_MAIN) != "":
			return false
		for extra: MmCardDefinition in extras:
			if Scenario.card_in_hand(running, running.hero(), extra.name) == -1:
				return false
		return land_names.is_empty() or Scenario.fetch_lands(running, land_names) == "")
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


## The Hero's permanent named [param card_name], the oldest of them.
func _named(engine: MmEngine, card_name: String) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, card_name)


## The objects the pending payment offers mana abilities of, each once, in ID order.
func _objects_offered(engine: MmEngine) -> Array[int]:
	var ids: Array[int] = []
	for action: MmAction in (engine.pending_decision() as PayManaDecision).actions:
		var activate: ActivateAbilityAction = action as ActivateAbilityAction
		if activate != null and not ids.has(activate.object_id):
			ids.append(activate.object_id)
	ids.sort()
	return ids


## The indexes of the pending priority decision's actions that activate an ability of
## [param object_id].
func _activations_of(engine: MmEngine, object_id: int) -> Array[int]:
	var indexes: Array[int] = []
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	for index: int in decision.actions.size():
		var activate: ActivateAbilityAction = decision.actions[index] as ActivateAbilityAction
		if activate != null and activate.object_id == object_id:
			indexes.append(index)
	return indexes


## The index of the action that activates ability [param ability_index] of
## [param object_id] in the pending priority decision, or -1.
func _ability_index(engine: MmEngine, object_id: int, ability_index: int) -> int:
	return Scenario.action_index(engine.pending_decision() as PriorityDecision, func(action: MmAction) -> bool:
		var activate: ActivateAbilityAction = action as ActivateAbilityAction
		return activate != null and activate.object_id == object_id and activate.ability_index == ability_index)


## Pays one step of the pending payment with [param object_id]'s mana ability for
## [param type].
func _pay_with(engine: MmEngine, object_id: int, type: Type) -> String:
	var decision: PayManaDecision = engine.pending_decision() as PayManaDecision
	if decision == null:
		return "Not a payment decision."
	for index: int in decision.actions.size():
		var activate: ActivateAbilityAction = decision.actions[index] as ActivateAbilityAction
		if activate != null and activate.object_id == object_id and activate.mana_type == type:
			return engine.submit(index)
	return "Object %d cannot pay with %s." % [object_id, Type.find_key(type)]
