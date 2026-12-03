extends GutTest
## The choices a spell asks as it resolves or is cast, for Feat of Resistance, Extinction
## Event and Settle Beyond Reality (engine ADR 0119 and ADR 0046's addendum): a color, odd or
## even, and one or both modes. The color is the other player's: that of the spell it
## answers, else the one most common among their creatures. Odd or even takes more value from
## the other player than from itself. Both modes are chosen when they may be, a FULL Agent
## simulating each way to choose them. Neither knows any card's name.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const RED := MmCardTypes.CardColor.RED
const GREEN := MmCardTypes.CardColor.GREEN


func test_it_chooses_the_color_of_the_other_players_spell_it_answers() -> void:
	var engine: MmEngine = _color_ready([Scenario.colored_creature("Elf", [GREEN]), Scenario.colored_creature("Wolf", [GREEN])])
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Bears")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Bait")), "")
	assert_eq(Scenario.pass_priority(engine), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.villain(), "Bolt"), [MmReference.to_object(bears)]), "")
	assert_eq(Scenario.pass_priority(engine), "")
	assert_eq(_cast_feat_to_color(engine, bears), "")
	var easy: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	var answer: int = AiScenario.ask(engine, easy)

	assert_eq(_color_of(engine, answer), RED, "Bolt's, not the green of the Villain's creatures.")
	assert_eq(easy.explain(), AiAgent.Reason.THEIR_COLOR)


func test_with_nothing_to_answer_it_chooses_the_color_most_common_among_the_other_players_creatures() -> void:
	var engine: MmEngine = _color_ready([Scenario.colored_creature("Goblin", [RED]), Scenario.colored_creature("Elf", [GREEN]),
		Scenario.colored_creature("Wolf", [GREEN])])
	assert_eq(_cast_feat_to_color(engine, Scenario.permanent_named(engine, engine.hero().id, "Bears")), "")
	var cheap: AiAgent = AiAgent.new(null, AiAgent.Mode.CHEAP)

	var answer: int = AiScenario.ask(engine, cheap)

	assert_eq(_color_of(engine, answer), GREEN)
	assert_eq(engine.submit(answer), "")


func test_a_cheap_agent_chooses_the_parity_that_exiles_more_of_the_other_players() -> void:
	var engine: MmEngine = _parity_ready()
	var cheap: AiAgent = AiAgent.new(null, AiAgent.Mode.CHEAP)

	var answer: int = AiScenario.ask(engine, cheap)

	assert_eq(answer, ChooseOddOrEvenDecision.Choice.EVEN, "Even takes the Villain's two creatures, odd the Hero's own.")


func test_a_full_agent_simulates_odd_and_even() -> void:
	var engine: MmEngine = _parity_ready()
	var easy: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	var answer: int = AiScenario.ask(engine, easy)

	assert_eq(answer, ChooseOddOrEvenDecision.Choice.EVEN)
	assert_eq(easy.explain(), AiAgent.Reason.BEST_SCORE)


func test_a_cheap_agent_chooses_both_modes_when_it_may() -> void:
	var engine: MmEngine = _modes_ready()
	var cheap: AiAgent = AiAgent.new(null, AiAgent.Mode.CHEAP)

	var answer: Variant = AiScenario.ask(engine, cheap)

	assert_eq(answer, [0, 1])
	assert_eq(engine.submit(answer), "")


func test_a_full_agent_simulates_each_way_to_choose_one_or_both() -> void:
	var engine: MmEngine = _modes_ready()
	var easy: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	var answer: Variant = AiScenario.ask(engine, easy)

	assert_eq(easy.explain(), AiAgent.Reason.BEST_SCORE)
	assert_eq(easy.explain_detail().count(": "), 3, "Both, the first alone and the second alone.")
	assert_eq(engine.submit(answer), "")


# --- Helpers ---------------------------------------------------------------------------


## An instant costing {0}: "Put a +1/+1 counter on target creature you control. Choose a
## color. It gains protection from that color until end of turn."
func _feat() -> MmCardDefinition:
	var protection: ProtectionFromChosenColorContinuousEffect = ProtectionFromChosenColorContinuousEffect.new()
	protection.affected = Scenario.targeted(0)
	return Scenario.instant("Feat", Scenario.mana_cost(0), [Scenario.target(Scenario.creature_you_control())],
		[Scenario.put_counters(MmCounter.Kind.PLUS_ONE_PLUS_ONE, 1, Scenario.targeted(0)), ChooseColorEffect.new(),
			Scenario.until_end_of_turn(protection)])


## A red instant costing {0}: "Bolt deals 3 damage to any target."
func _bolt() -> MmCardDefinition:
	var bolt: MmCardDefinition = Scenario.free_shock("Bolt", 3)
	bolt.color_indicator = [RED]
	return bolt


## Casts Feat at [param target] and passes until its color is asked.
func _cast_feat_to_color(engine: MmEngine, target: int) -> String:
	var error: String = Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Feat"),
		[MmReference.to_object(target)])
	return error if error != "" else AiScenario.pass_to(engine, engine.hero().id, ChooseColorDecision)


func _color_of(engine: MmEngine, answer: int) -> MmCardTypes.CardColor:
	return (engine.pending_decision() as ChooseColorDecision).colors[answer]


func _color_ready(villain_creatures: Array[MmCardDefinition]) -> MmEngine:
	var hand: Array[MmCardDefinition] = [_feat(), Scenario.instant("Bait", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])]
	var villain_hand: Array[MmCardDefinition] = [_bolt()]
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Bears", 2, 2)], villain_creatures, hand, villain_hand)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


## The Hero holds One and Three, of mana values 1 and 3, and the Villain Zero and Nil, of 0,
## and the Hero's Extinction asks odd or even.
func _parity_ready() -> MmEngine:
	var parity: ManaValueFilter = ManaValueFilter.new()
	parity.is_of_chosen_parity = true
	var extinction: MmCardDefinition = Scenario.sorcery("Extinction", Scenario.mana_cost(0), [],
		[ChooseOddOrEvenEffect.new(), Scenario.exile(Scenario.each_creature(parity))])
	var fetch: MmCardDefinition = Scenario.free_seek("Creature Fetch",
		Scenario.search(Scenario.of_type(MmCardTypes.CardType.CREATURE), 2, MmZone.Kind.BATTLEFIELD))
	var one: MmCardDefinition = Scenario.creature("One", 2, 2, [], Scenario.mana_cost(1))
	var three: MmCardDefinition = Scenario.creature("Three", 3, 3, [], Scenario.mana_cost(3))
	var villains: Array[MmCardDefinition] = [Scenario.creature("Zero", 3, 3), Scenario.creature("Nil", 3, 3)]
	var hand: Array[MmCardDefinition] = [fetch, extinction]
	var deck: Array[MmCardDefinition] = [fetch, extinction, one, three]
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(no_cards, villains, deck)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, no_cards, villains, hand, no_cards, 3,
		MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	if engine == null:
		return null
	assert_eq(Scenario.fetch_lands(engine, ["One", "Three"], "Creature Fetch"), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Extinction")), "")
	assert_eq(AiScenario.pass_to(engine, engine.hero().id, ChooseOddOrEvenDecision), "")
	return engine


## The Hero's Settle, "Choose one or both — • Settle deals 2 damage to target creature you
## don't control. • Put a +1/+1 counter on target creature you control.", asks its modes.
func _modes_ready() -> MmEngine:
	var settle: MmCardDefinition = Scenario.free_modal("Settle", [
		Scenario.ability_mode([Scenario.target(Scenario.creature_you_dont_control())],
			[Scenario.deal_damage(2, Scenario.targeted(0))]),
		Scenario.ability_mode([Scenario.target(Scenario.creature_you_control())],
			[Scenario.put_counters(MmCounter.Kind.PLUS_ONE_PLUS_ONE, 1, Scenario.targeted(0))]),
	])
	(settle.abilities[0] as SpellAbility).most_modes = 2
	var hand: Array[MmCardDefinition] = [settle]
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Bears", 2, 2)], [Scenario.creature("Elf", 2, 2)], hand)
	assert_not_null(engine, "No seed gave the needed hand.")
	if engine != null:
		assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
			Scenario.card_in_hand(engine, engine.hero(), "Settle"))), "")
	return engine
