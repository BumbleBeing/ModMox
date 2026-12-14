extends GutTest
## The payment planner, which Auto-tap uses for the Hero (game ADR 0031), weighs every way to
## finish a payment and takes the one that leaves the most to do with what stays untapped:
## the most other cards castable, each alone and then together, then the most activated
## abilities payable, then the fewest creatures tapped, then the most mana and colors.
## What is read is the game as the payer sees it: their hand, graveyard and permanents.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Step := MmTurn.Step
const Type := MmMana.Type


func test_a_basic_land_pays_green_and_the_land_of_three_colors_is_kept_for_the_black_card() -> void:
	var engine: MmEngine = _ready_to_pay(["Savage", "Forest", "Mountain"], [_bear(), _one_drop("Thrull", Type.BLACK)])
	_assert_older(engine, "Savage", "Forest")

	_cast_and_let_the_agent_pay(engine, "Bear")

	assert_eq(_tapped(engine), ["Forest", "Mountain"] as Array[String], "Only the Savage makes black for the Thrull.")


func test_generic_mana_is_paid_by_the_color_with_lands_to_spare() -> void:
	var twin_flame: MmCardDefinition = Scenario.creature("Twin Flame", 2, 2, [], Scenario.mana_cost(0, [Type.RED, Type.RED]))
	var engine: MmEngine = _ready_to_pay(["Mountain", "Mountain", "Mountain", "Mountain", "Forest"],
		[_colorless("Pair", 2), twin_flame, _one_drop("Sprout", Type.GREEN)])

	_cast_and_let_the_agent_pay(engine, "Pair")

	assert_eq(_tapped(engine), ["Mountain", "Mountain"] as Array[String],
		"Two Mountains and the Forest still pay for the Twin Flame or the Sprout.")


func test_a_card_too_expensive_to_cast_keeps_no_land_untapped() -> void:
	var engine: MmEngine = _ready_to_pay(["Forest", "Mountain"],
		[_colorless("Scout", 1), _dragon(), _one_drop("Sprout", Type.GREEN)])

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Mountain"] as Array[String], "One land never pays for the Dragon; the Forest pays for the Sprout.")


func test_a_land_in_hand_still_to_be_played_counts_as_left() -> void:
	var twin_flame: MmCardDefinition = Scenario.creature("Twin Flame", 2, 2, [], Scenario.mana_cost(0, [Type.RED, Type.RED]))
	var engine: MmEngine = _ready_to_pay(["Mountain", "Forest"],
		[_colorless("Scout", 1), twin_flame, _wurm(), Scenario.basic_land("Mountain")], [], true)
	_assert_older(engine, "Mountain", "Forest")

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Forest"] as Array[String], "The Mountain in hand and the one in play pay for the Twin Flame.")


func test_a_land_in_hand_counts_for_nothing_once_the_land_for_the_turn_is_played() -> void:
	var twin_flame: MmCardDefinition = Scenario.creature("Twin Flame", 2, 2, [], Scenario.mana_cost(0, [Type.RED, Type.RED]))
	var engine: MmEngine = _ready_to_pay(["Mountain", "Forest"],
		[_colorless("Scout", 1), twin_flame, _wurm(), Scenario.basic_land("Mountain")])
	_assert_older(engine, "Mountain", "Forest")

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Mountain"] as Array[String], "Nothing is left to cast either way, so the older land pays.")


func test_a_creature_pays_before_a_land_when_only_that_keeps_a_card_castable() -> void:
	var engine: MmEngine = _ready_to_pay(["Mountain"], [_colorless("Scout", 1), _one_drop("Goblin", Type.RED)],
		[AiScenario.free_alpha("llanowar_elves")])

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Llanowar Elves"] as Array[String], "The Mountain still pays for the Goblin.")


func test_what_is_left_pays_for_two_cards_at_once_and_not_only_for_each_alone() -> void:
	var engine: MmEngine = _ready_to_pay(["Forest", "Mountain", "Swamp", "Savage"],
		[_colorless("Pair", 2), _one_drop("Sprout", Type.GREEN), _one_drop("Goblin", Type.RED)])
	_assert_older(engine, "Mountain", "Swamp")

	_cast_and_let_the_agent_pay(engine, "Pair")

	var tapped: Array[String] = _tapped(engine)
	assert_eq(tapped.size(), 2)
	assert_has(tapped, "Swamp", "The Savage and the Swamp alone would pay for the Sprout or the Goblin, never both.")
	assert_does_not_have(tapped, "Savage", "A basic land pays generic mana before the land of three colors.")


func test_a_colorless_land_pays_generic_mana_before_a_forest() -> void:
	var engine: MmEngine = _ready_to_pay(["Forest", "Quarry"], [_colorless("Scout", 1)])
	_assert_older(engine, "Forest", "Quarry")

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Quarry"] as Array[String], "The Forest's green is worth more left than colorless mana.")


func test_a_colorless_artifact_pays_generic_mana_before_a_forest() -> void:
	var stone: MmCardDefinition = Scenario.artifact("Stone", [Scenario.tap_for_mana(Type.COLORLESS, 1)])
	var engine: MmEngine = _ready_to_pay(["Forest"], [_colorless("Scout", 1)], [stone])

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Stone"] as Array[String])


func test_a_land_is_kept_for_an_activated_ability_that_costs_its_color() -> void:
	var engine: MmEngine = _ready_to_pay(["Mountain", "Forest"], [_colorless("Scout", 1)], [_firebreather()])
	_assert_older(engine, "Mountain", "Forest")

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Forest"] as Array[String], "The Mountain still pays for the Firebreather's ability.")


func test_a_card_in_hand_is_kept_castable_before_an_activated_ability() -> void:
	var engine: MmEngine = _ready_to_pay(["Forest", "Mountain"],
		[_colorless("Scout", 1), _one_drop("Sprout", Type.GREEN)], [_firebreather()])
	_assert_older(engine, "Forest", "Mountain")

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Mountain"] as Array[String], "The Sprout counts for more than the Firebreather's ability.")


func test_a_land_is_kept_for_a_card_with_flashback_in_the_graveyard() -> void:
	var echo: MmCardDefinition = Scenario.flashback_sorcery("Echo", [], [Scenario.gain_life(1, Scenario.you())],
		Scenario.flashback(Scenario.mana_cost(0, [Type.RED])))
	var engine: MmEngine = _ready_to_pay(["Mountain", "Forest"], [_colorless("Scout", 1), echo])
	_assert_older(engine, "Mountain", "Forest")
	assert_eq(Scenario.cast_and_resolve(engine, "Echo"), "")
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Echo"), -1)

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Forest"] as Array[String], "The Mountain still pays for the Echo's flashback.")


func test_a_land_is_kept_for_a_card_with_escape_in_the_graveyard() -> void:
	var no_costs: Array[MmCost] = []
	var echo: MmCardDefinition = Scenario.sorcery("Echo", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
	echo.abilities.append(Scenario.escape(Scenario.mana_cost(0, [Type.RED]), no_costs))
	var engine: MmEngine = _ready_to_pay(["Mountain", "Forest"], [_colorless("Scout", 1), echo])
	_assert_older(engine, "Mountain", "Forest")
	assert_eq(Scenario.cast_and_resolve(engine, "Echo"), "")
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Echo"), -1)

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Forest"] as Array[String], "The Mountain still pays for the Echo's escape.")


func test_a_land_is_kept_for_an_emblems_ability() -> void:
	var ember: MmCardDefinition = Scenario.emblem("Ember",
		[Scenario.activated(Scenario.mana_cost(0, [Type.RED]), [], [Scenario.gain_life(1, Scenario.you())])])
	var engine: MmEngine = _ready_to_pay(["Mountain", "Forest"], [_colorless("Scout", 1)], [], false, [ember])
	_assert_older(engine, "Mountain", "Forest")

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Forest"] as Array[String], "The Mountain still pays for the Ember's ability.")


func test_a_hybrid_symbol_is_paid_by_the_color_the_hand_can_spare() -> void:
	var mongrel: MmCardDefinition = Scenario.creature("Mongrel", 2, 2, [],
		Scenario.hybrid_cost(0, [[Type.RED, Type.GREEN]]))
	var engine: MmEngine = _ready_to_pay(["Forest", "Mountain"], [mongrel, _dragon(), _one_drop("Sprout", Type.GREEN)])
	_assert_older(engine, "Forest", "Mountain")

	_cast_and_let_the_agent_pay(engine, "Mongrel")

	assert_eq(_tapped(engine), ["Mountain"] as Array[String], "The Forest still pays for the Sprout.")


func test_two_hybrid_symbols_that_share_a_color_are_paid_in_the_order_that_pays_both() -> void:
	# The engine puts red on the first symbol it pays, {B/R}, so the Swamp must pay first.
	var hound: MmCardDefinition = Scenario.creature("Hound", 2, 2, [],
		Scenario.hybrid_cost(0, [[Type.BLACK, Type.RED], [Type.RED, Type.GREEN]]))
	var engine: MmEngine = _ready_to_pay(["Mountain", "Swamp"], [hound])
	_assert_older(engine, "Mountain", "Swamp")

	_cast_and_let_the_agent_pay(engine, "Hound")

	assert_eq(Scenario.names(engine, engine.game_state().stack), ["Hound"], "The cast was paid for.")
	assert_eq(_tapped(engine), ["Mountain", "Swamp"] as Array[String])


func test_a_source_is_left_untapped_while_its_own_ability_could_still_be_paid_for() -> void:
	var engine: MmEngine = _ready_to_pay(["Forest", "Mountain"], [_colorless("Scout", 1)], [_engine_artifact()])
	_assert_older(engine, "Forest", "Mountain")

	_cast_and_let_the_agent_pay(engine, "Scout")

	assert_eq(_tapped(engine), ["Forest"] as Array[String], "A land pays, and the other pays for the Engine's ability.")


func test_the_source_a_cost_taps_is_not_counted_as_mana_left() -> void:
	var raider: MmCardDefinition = Scenario.creature("Raider", 2, 1, [], Scenario.mana_cost(1, [Type.RED]))
	var engine: MmEngine = _ready_to_pay(["Mountain", "Forest"], [raider], [_engine_artifact()])
	_assert_older(engine, "Mountain", "Forest")
	var artifact: int = Scenario.permanent_named(engine, engine.hero().id, "Engine")

	_activate_and_let_the_agent_pay(engine, artifact, 1)

	assert_eq(_tapped(engine), ["Engine", "Mountain"] as Array[String],
		"The Engine taps for its own cost, so one land is left and the Raider cannot be cast either way.")


# --- Helpers ---------------------------------------------------------------------------



func test_a_land_that_also_makes_mana_for_life_pays_its_own_color_for_free() -> void:
	var engine: MmEngine = _ready_to_pay(["Grove"], [_one_drop("Sprout", Type.GREEN)])
	var life: int = engine.hero().life

	_cast_and_let_the_agent_pay(engine, "Sprout")

	assert_eq(_tapped(engine), ["Grove"] as Array[String])
	assert_eq(engine.hero().life, life, "Its \"{T}: Add {G}\" pays, not 1 life for any color.")


func test_mana_for_life_pays_a_color_nothing_else_makes() -> void:
	var engine: MmEngine = _ready_to_pay(["Grove"], [_one_drop("Drop", Type.BLUE)])
	var life: int = engine.hero().life

	_cast_and_let_the_agent_pay(engine, "Drop")

	assert_eq(_tapped(engine), ["Grove"] as Array[String])
	assert_eq(engine.hero().life, life - 1)


func test_a_free_source_pays_generic_mana_before_mana_for_life() -> void:
	var engine: MmEngine = _ready_to_pay(["Grove", "Forest", "Forest"], [_bear()])
	var life: int = engine.hero().life

	_cast_and_let_the_agent_pay(engine, "Bear")

	assert_eq(engine.hero().life, life, "Two of the three lands pay {1}{G} with no life paid.")


func test_a_land_that_adds_every_color_at_once_pays_blue() -> void:
	var engine: MmEngine = _ready_to_pay(["Prism"], [_one_drop("Drop", Type.BLUE)])

	_cast_and_let_the_agent_pay(engine, "Drop")

	assert_eq(_tapped(engine), ["Prism"] as Array[String])
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Drop"), -1, "The Drop was cast.")

func test_a_lens_turns_a_lands_mana_into_a_color_nothing_else_makes() -> void:
	var engine: MmEngine = _ready_to_pay(["Swamp"], [_one_drop("Drop", Type.BLUE)], [_lens()])

	_cast_and_let_the_agent_pay(engine, "Drop")

	assert_eq(_tapped(engine), ["Lens", "Swamp"] as Array[String])
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Drop"), -1, "The Drop was cast.")


func test_a_lens_is_used_only_for_a_color_the_lands_cannot_pay() -> void:
	var twin: MmCardDefinition = Scenario.creature("Twin", 2, 2, [], Scenario.mana_cost(0, [Type.BLUE, Type.BLUE]))
	var needs_it: MmEngine = _ready_to_pay(["Swamp", "Island"], [twin], [_lens()])
	var does_not: MmEngine = _ready_to_pay(["Swamp", "Island"], [_one_drop("Drop", Type.BLUE)], [_lens()])

	_cast_and_let_the_agent_pay(needs_it, "Twin")
	_cast_and_let_the_agent_pay(does_not, "Drop")

	assert_eq(_tapped(needs_it), ["Island", "Lens", "Swamp"] as Array[String], "The Island pays one {U}, the Lens the other.")
	assert_eq(needs_it.game_state().stack.size(), 1, "The Twin was cast.")
	assert_eq(_tapped(does_not), ["Island"] as Array[String])


func test_a_land_that_pays_four_for_every_color_pays_two_colors_the_others_cannot() -> void:
	var duo: MmCardDefinition = Scenario.creature("Duo", 2, 2, [], Scenario.mana_cost(0, [Type.WHITE, Type.BLUE]))
	var engine: MmEngine = _ready_to_pay(["Chromatic", "Mountain", "Mountain", "Mountain", "Mountain"], [duo])

	_cast_and_let_the_agent_pay(engine, "Duo")

	assert_eq(_tapped(engine), ["Chromatic", "Mountain", "Mountain", "Mountain", "Mountain"] as Array[String],
		"Tapping it for {W} alone would leave no {U}.")
	assert_eq(engine.game_state().stack.size(), 1, "The Duo was cast.")


## An artifact costing {0} with Prophetic Prism's "{1}, {T}: Add one mana of any color."
func _lens() -> MmCardDefinition:
	return Scenario.artifact("Lens", [Scenario.activated(Scenario.mana_cost(1), [TapCost.new()], [Scenario.any_color()])])


## A 2/2 creature costing {1}{G}.
func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2, [], Scenario.mana_cost(1, [Type.GREEN]))


## A 1/1 creature costing one mana of [param type].
func _one_drop(card_name: String, type: MmMana.Type) -> MmCardDefinition:
	return Scenario.creature(card_name, 1, 1, [], Scenario.mana_cost(0, [type]))


## A creature costing [param generic] generic mana.
func _colorless(card_name: String, generic: int) -> MmCardDefinition:
	return Scenario.creature(card_name, generic, generic, [], Scenario.mana_cost(generic))


## A 7/7 creature costing {4}{R}{R}{R}.
func _dragon() -> MmCardDefinition:
	return Scenario.creature("Dragon", 7, 7, [], Scenario.mana_cost(4, [Type.RED, Type.RED, Type.RED]))


## An 8/8 creature costing {5}{G}{G}{G}.
func _wurm() -> MmCardDefinition:
	return Scenario.creature("Wurm", 8, 8, [], Scenario.mana_cost(5, [Type.GREEN, Type.GREEN, Type.GREEN]))


## A 1/1 creature costing {0}: "{R}: You gain 1 life."
func _firebreather() -> MmCardDefinition:
	return Scenario.creature("Firebreather", 1, 1,
		[Scenario.activated(Scenario.mana_cost(0, [Type.RED]), [], [Scenario.gain_life(1, Scenario.you())])])


## An artifact costing {0}: "{T}: Add {C}." and "{1}, {T}: You gain 1 life."
func _engine_artifact() -> MmCardDefinition:
	return Scenario.artifact("Engine", [Scenario.tap_for_mana(Type.COLORLESS, 1),
		Scenario.activated(Scenario.mana_cost(1), [TapCost.new()], [Scenario.gain_life(1, Scenario.you())])])


## A land with no abilities, played to use up the land for the turn.
func _dry_well() -> MmCardDefinition:
	var definition: MmCardDefinition = Scenario.vanilla("Dry Well")
	definition.card_types = [MmCardTypes.CardType.LAND]
	return definition


## The land named [param land_name]: a basic land, the Chromatic, a land with "{T}: Add {W}."
## and then the Chromatic Mod's "{4}, {T}: Add {W}{U}{B}{R}{G}.", in the order a Plains with
## the Mod has them, the Savage ("{T}: Add {B}, {R}, or {G}."),
## the Quarry ("{T}: Add {C}.") or the Grove, a Forest with the Confluent Mod's "{T}, Pay 1
## life: Add one mana of any color." before its own "{T}: Add {G}.", or the Prism, a Plains with
## "{T}: Add {W}{U}{B}{R}{G}." before its own "{T}: Add {W}.".
func _land(land_name: String) -> MmCardDefinition:
	if land_name == "Chromatic":
		var chromatic: MmCardDefinition = Scenario.mana_land("Chromatic", Type.WHITE, 1)
		var every_color: Array[MmEffect] = []
		for type: MmMana.Type in MmMana.COLORS:
			every_color.append(Scenario.add_mana(type, 1))
		var abilities: Array[MmAbility] = chromatic.abilities.duplicate()
		abilities.append(Scenario.activated(Scenario.mana_cost(4), [TapCost.new()], every_color))
		chromatic.abilities = abilities
		return chromatic
	if land_name == "Prism":
		var prism: MmCardDefinition = Scenario.basic_land("Plains")
		prism.name = "Prism"
		var every_color: Array[MmEffect] = []
		for type: MmMana.Type in MmMana.COLORS:
			every_color.append(Scenario.add_mana(type, 1))
		prism.abilities = [Scenario.activated(null, [TapCost.new()], every_color)]
		return prism
	if land_name == "Grove":
		var grove: MmCardDefinition = Scenario.basic_land("Forest")
		grove.name = "Grove"
		var life: PayLifeCost = PayLifeCost.new()
		life.amount = 1
		grove.abilities = [Scenario.activated(null, [TapCost.new(), life], [Scenario.any_color()])]
		return grove
	if land_name == "Savage":
		return Scenario.choice_land("Savage", [Type.BLACK, Type.RED, Type.GREEN])
	if land_name == "Quarry":
		var quarry: MmCardDefinition = Scenario.vanilla("Quarry")
		quarry.card_types = [MmCardTypes.CardType.LAND]
		quarry.abilities = [Scenario.tap_for_mana(Type.COLORLESS, 1)]
		return quarry
	return Scenario.basic_land(land_name)


## The Hero in their main phase on Game Turn 3 with [param permanents] (cast for {0} on Game
## Turn 1) and the lands named in [param land_names], the first the oldest, holding
## [param held], and with the [param emblems]. Their land for the turn is played, a Dry
## Well that makes no mana, unless [param keeps_land_play].
func _ready_to_pay(land_names: Array[String], held: Array[MmCardDefinition], permanents: Array[MmCardDefinition] = [],
		keeps_land_play: bool = false, emblems: Array[MmCardDefinition] = []) -> MmEngine:
	var extras: Array[MmCardDefinition] = [Scenario.free_land_fetch(), _dry_well()]
	extras.append_array(held)
	var deck: Array[MmCardDefinition] = []
	for card: MmCardDefinition in permanents + extras:
		deck.append_array(Scenario.copies(card, 4))
	var fetched: Dictionary[String, int] = {}
	for land_name: String in land_names:
		fetched[land_name] = fetched.get(land_name, 0) + 1
	for land_name: String in fetched:
		deck.append_array(Scenario.copies(_land(land_name), fetched[land_name] + 2))
	var setup: MmEncounterSetup = Scenario.setup_with(deck, Scenario.copies(Scenario.vanilla("Card"), 40))
	setup.hero.emblems = emblems
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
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
		if Scenario.fetch_lands(running, land_names) != "":
			return false
		return keeps_land_play or _play_the_dry_well(running))
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


## Plays a Dry Well from the Hero's hand, which uses up their land for the turn.
func _play_the_dry_well(engine: MmEngine) -> bool:
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	if decision == null:
		return false
	var index: int = Scenario.play_land_index(decision, Scenario.card_in_hand(engine, engine.hero(), "Dry Well"))
	return index != -1 and engine.submit(index) == ""


## Checks that the Hero's permanent named [param older] came before the one named [param newer].
func _assert_older(engine: MmEngine, older: String, newer: String) -> void:
	var hero_id: int = engine.hero().id
	assert_lt(Scenario.permanent_named(engine, hero_id, older), Scenario.permanent_named(engine, hero_id, newer),
		"%s is older than %s." % [older, newer])


## Casts the card named [param card_name] and lets a Normal Agent pay for it, as Auto-tap does.
func _cast_and_let_the_agent_pay(engine: MmEngine, card_name: String) -> void:
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	var index: int = Scenario.cast_index(decision, Scenario.card_in_hand(engine, engine.hero(), card_name))
	assert_ne(index, -1, "%s can be cast." % card_name)
	if index == -1:
		return
	assert_eq(engine.submit(index), "")
	_let_the_agent_pay(engine)


## Activates ability number [param ability_index] of [param object_id] and lets a Normal
## Agent pay for it.
func _activate_and_let_the_agent_pay(engine: MmEngine, object_id: int, ability_index: int) -> void:
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	var index: int = Scenario.action_index(decision, func(action: MmAction) -> bool:
		var activate: ActivateAbilityAction = action as ActivateAbilityAction
		return activate != null and activate.object_id == object_id and activate.ability_index == ability_index)
	assert_ne(index, -1, "The ability can be activated.")
	if index == -1:
		return
	assert_eq(engine.submit(index), "")
	_let_the_agent_pay(engine)


## Answers every step of the payment being asked with a Normal Agent.
func _let_the_agent_pay(engine: MmEngine) -> void:
	var agent: AiAgent = AiAgent.new()
	while engine.pending_decision() is PayManaDecision:
		assert_eq(AiScenario.let_answer(engine, agent), "")
		assert_eq(agent.explain(), AiAgent.Reason.PAYMENT_PLAN)


## The names of the Hero's tapped permanents, in alphabetical order.
func _tapped(engine: MmEngine) -> Array[String]:
	var names: Array[String] = []
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		if permanent.controller_id == engine.hero().id and permanent.is_tapped:
			names.append(engine.game_state().characteristics_of(permanent).name)
	names.sort()
	return names
