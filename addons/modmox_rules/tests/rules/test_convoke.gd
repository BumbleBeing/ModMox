extends GutTest
## The keyword convoke (CR 702.51a, engine ADR 0113): "Your creatures can help cast this
## spell. Each creature you tap while casting this spell pays for {1} or one mana of that
## creature's color." While its spell's mana is paid, each untapped creature its caster
## controls may be tapped to pay one generic mana, or one mana of a color it has.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const G: MmMana.Type = MmMana.Type.GREEN
const W: MmMana.Type = MmMana.Type.WHITE
const GREEN: MmCardTypes.CardColor = MmCardTypes.CardColor.GREEN
const WHITE: MmCardTypes.CardColor = MmCardTypes.CardColor.WHITE

## The setup _creatures_ready() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_two_green_creatures_pay_a_green_symbol_and_a_generic_and_become_tapped() -> void:
	var engine: MmEngine = _creatures_ready([_green("Bear"), _green("Wolf")], [Scenario.convoker("Gather", Scenario.mana_cost(1, [G]))])
	var bear: int = _hero_permanent(engine, "Bear")
	var wolf: int = _hero_permanent(engine, "Wolf")
	var gather: int = Scenario.card_in_hand(engine, engine.hero(), "Gather")
	var life: int = engine.hero().life

	assert_true(Scenario.offers_cast(engine, gather), "No lands, but two green creatures.")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, gather)), "")
	assert_eq(Scenario.convokes_offered(engine), [[bear, G], [wolf, G]])
	assert_eq(Scenario.convoke_with(engine, wolf), "")
	assert_eq(Scenario.convokes_offered(engine), [[bear, G]], "A tapped creature convokes no more.")
	assert_eq(Scenario.convoke_with(engine, bear), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_true(engine.game_state().object(bear).is_tapped)
	assert_true(engine.game_state().object(wolf).is_tapped)
	assert_eq(engine.hero().life, life + 1)


func test_a_white_creature_pays_no_green_symbol() -> void:
	var engine: MmEngine = _creatures_ready([Scenario.colored_creature("Lion", [WHITE])],
		[Scenario.convoker("Gather", Scenario.mana_cost(0, [G]))])

	assert_false(Scenario.offers_cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Gather")),
		"CR 702.51a: one mana of that creature's color.")


func test_a_colorless_creature_pays_generic_mana_only_never_a_color_or_colorless_symbol() -> void:
	var engine: MmEngine = _creatures_ready([Scenario.creature("Golem", 1, 1)],
		[Scenario.convoker("Gather", Scenario.mana_cost(1)), Scenario.convoker("Green Gather", Scenario.mana_cost(0, [G])),
			Scenario.convoker("Grey Gather", Scenario.mana_cost(0, [MmMana.Type.COLORLESS]))])
	var golem: int = _hero_permanent(engine, "Golem")

	assert_false(Scenario.offers_cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Green Gather")))
	assert_false(Scenario.offers_cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Grey Gather")),
		"{C} is no color, and {1} is generic.")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Gather"))), "")
	assert_eq(Scenario.convokes_offered(engine), [[golem, MmMana.NO_TYPE]])
	assert_eq(Scenario.convoke_with(engine, golem), "")
	assert_true(engine.game_state().object(golem).is_tapped)


func test_a_creature_of_two_colors_is_offered_as_either_and_pays_the_one_chosen() -> void:
	var engine: MmEngine = _creatures_ready([Scenario.colored_creature("Knight", [GREEN, WHITE]), _green("Bear")],
		[Scenario.convoker("Gather", Scenario.mana_cost(0, [G, W]))])
	var knight: int = _hero_permanent(engine, "Knight")
	var bear: int = _hero_permanent(engine, "Bear")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Gather"))), "")

	assert_eq(Scenario.convokes_offered(engine), [[knight, W], [knight, G], [bear, G]], "In WUBRG order.")
	assert_eq(Scenario.convoke_with(engine, knight, W), "")
	var paying: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_eq(paying.remaining_symbols, [G] as Array[MmMana.Type], "The Knight paid {W}.")
	assert_eq(Scenario.convoke_with(engine, bear), "")
	assert_true(engine.game_state().stack.objects().size() == 1)


func test_a_creature_cast_this_turn_may_convoke() -> void:
	# Convoke is not the creature's {T} (CR 302.6 restricts only that).
	var engine: MmEngine = _creatures_ready([] as Array[MmCardDefinition],
		[Scenario.convoker("Gather", Scenario.mana_cost(0, [G])), _green("Cub")])

	assert_eq(Scenario.cast_and_resolve(engine, "Cub"), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	var cub: int = _hero_permanent(engine, "Cub")
	var gather: int = Scenario.card_in_hand(engine, engine.hero(), "Gather")

	assert_true(Scenario.offers_cast(engine, gather))
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, gather)), "")
	assert_eq(Scenario.convoke_with(engine, cub), "")
	assert_true(engine.game_state().object(cub).is_tapped)


func test_a_creature_that_taps_for_mana_pays_once_either_way() -> void:
	# The Elf's {T}: Add {W} or a tap for convoke, never both.
	var elf: MmCardDefinition = Scenario.colored_creature("Elf", [WHITE], 1, 1, [Scenario.tap_for_mana(W, 1)])
	var engine: MmEngine = _creatures_ready([elf], [Scenario.convoker("Gather", Scenario.mana_cost(1, [W]))])

	assert_false(Scenario.offers_cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Gather")), "One Elf pays one of {1}{W}.")


func test_a_spell_without_convoke_is_not_paid_by_creatures() -> void:
	var plain: MmCardDefinition = Scenario.instant("Plain", Scenario.mana_cost(1), [], [Scenario.gain_life(1, Scenario.you())])
	var engine: MmEngine = _creatures_ready([_green("Bear")], [plain])

	assert_false(Scenario.offers_cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Plain")))


func test_a_copy_and_a_replay_pay_the_same() -> void:
	var engine: MmEngine = _creatures_ready([_green("Bear"), _green("Wolf")], [Scenario.convoker("Gather", Scenario.mana_cost(1, [G]))])
	var bear: int = _hero_permanent(engine, "Bear")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Gather"))), "")
	assert_eq(Scenario.convoke_with(engine, bear), "")

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(5))
	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())

	assert_eq(replayed.fingerprint(), engine.fingerprint())
	assert_eq(Scenario.convokes_offered(copy), Scenario.convokes_offered(engine))
	assert_eq(Scenario.convoke_with(copy, _hero_permanent(copy, "Wolf")), "")
	assert_eq(copy.game_state().stack.objects().size(), 1)


func _green(card_name: String) -> MmCardDefinition:
	return Scenario.colored_creature(card_name, [GREEN])


func _hero_permanent(engine: MmEngine, card_name: String) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, card_name)


## The Hero in their main phase on Game Turn 3, with [param permanents] cast on the first
## turns, no lands, and holding [param held].
func _creatures_ready(permanents: Array[MmCardDefinition], held: Array[MmCardDefinition]) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	_setup = Scenario.combat_setup(permanents, no_cards, held)
	var engine: MmEngine = Scenario.permanents_ready_with(_setup, permanents, no_cards, held, no_cards, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
