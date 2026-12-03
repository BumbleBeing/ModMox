extends GutTest
## "Create a tapped [token]" (CR 110.5b, 111.2), as Melded Moxite's "Create a tapped 2/2
## colorless Robot artifact creature token", and "... that's tapped and attacking" (CR
## 508.4), as War Effort's Warrior: the token is tapped as it arrives, so its "enters"
## abilities and everything else that sees it arrive see it tapped. It untaps as any
## permanent does, in its controller's untap step.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_a_spell_creates_a_tapped_token() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_tapped_tokens("Muster Robots", _robot())])

	assert_eq(Scenario.cast_and_resolve(engine, "Muster Robots"), "")

	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1)
	assert_true(engine.game_state().object(tokens[0]).is_tapped, "CR 110.5b")
	var created: Array[MmEvent] = Scenario.events_of(engine, TokenCreatedEvent)
	assert_true((created.back() as TokenCreatedEvent).tapped_on_arrival)
	assert_eq(Scenario.events_of(engine, TapEvent).size(), 0, "Tapped as it arrives, never tapped after.")


func test_its_enters_ability_sees_it_arrive_tapped() -> void:
	var tapped_robot: MmCardDefinition = _robot()
	var sees_tapped: IfEffect = Scenario.if_then(Scenario.condition(TriggeringObjectSelection.new(), IsTappedFilter.new()),
		Scenario.gain_life(1, Scenario.you()))
	var watcher: MmCardDefinition = Scenario.enchantment("Watcher",
		[Scenario.triggered(Scenario.enters(Scenario.of_type(MmCardTypes.CardType.CREATURE)), [sees_tapped])])
	var engine: MmEngine = _hero_main([watcher], [Scenario.free_tapped_tokens("Muster Robots", tapped_robot)])
	var life: int = engine.hero().life

	assert_eq(Scenario.cast_and_resolve(engine, "Muster Robots"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().life, life + 1)


func test_a_creation_a_replacement_effect_changes_stays_tapped() -> void:
	# CR 614.1c: the counters are added to the same creation, which still makes it tapped.
	var engine: MmEngine = _hero_main([], [Scenario.free_muster(), Scenario.free_tapped_tokens("Muster Robots", _robot())])
	assert_eq(Scenario.cast_and_resolve(engine, "Muster"), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Muster Robots"), "")

	var robot: int = Scenario.tokens_on_battlefield(engine)[0]
	assert_true(engine.game_state().object(robot).is_tapped)
	assert_eq(Scenario.counters_on(engine, robot, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1)


func test_it_untaps_in_its_controllers_next_untap_step() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_tapped_tokens("Muster Robots", _robot())])
	assert_eq(Scenario.cast_and_resolve(engine, "Muster Robots"), "")
	var robot: int = Scenario.tokens_on_battlefield(engine)[0]

	assert_eq(Scenario.play_until_step(engine, engine.game_state().game_turn + 2, Step.UPKEEP), "")

	assert_false(engine.game_state().object(robot).is_tapped, "CR 502.3")


func test_a_token_created_tapped_and_attacking_is_tapped_attacks_and_deals_its_damage() -> void:
	var warrior: MmCardDefinition = Scenario.token(1, 1, [MmCardTypes.CardColor.RED], ["Warrior"])
	var war_banner: MmCardDefinition = Scenario.artifact("War Banner",
		[Scenario.triggered(AttackersDeclaredTrigger.new(), [Scenario.tapped_attacking_tokens(warrior)])])
	var engine: MmEngine = Scenario.combat_ready([war_banner, Scenario.creature("Bear", 2, 2)], [])
	assert_not_null(engine, "No seed gave the needed hands.")
	Scenario.declare_attackers(engine, [Scenario.permanent_named(engine, engine.hero().id, "Bear")])

	assert_eq(Scenario.resolve_stack(engine), "")

	var made: int = Scenario.tokens_on_battlefield(engine)[0]
	assert_true(engine.game_state().object(made).is_tapped)
	assert_true(engine.game_state().combat.is_attacking(made), "CR 508.4")
	Scenario.pass_until_step(engine, Step.POSTCOMBAT_MAIN)
	assert_eq(engine.villain().life, 17, "The Bear's 2 and the Warrior's 1.")


## A 2/2 colorless Robot artifact creature token.
func _robot() -> MmCardDefinition:
	var robot: MmCardDefinition = Scenario.token(2, 2, [], ["Robot"])
	robot.card_types = [MmCardTypes.CardType.ARTIFACT, MmCardTypes.CardType.CREATURE]
	return robot


func _hero_main(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var no_permanents: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hero_extras, no_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
