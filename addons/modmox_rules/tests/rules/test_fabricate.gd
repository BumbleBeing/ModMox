extends GutTest
## The keyword fabricate (CR 702.123a): "When this permanent enters, you may put N +1/+1
## counters on it. If you don't, create N 1/1 colorless Servo artifact creature tokens." The
## "you may" is asked only while the permanent is still on the battlefield as the ability
## resolves; one that has left can't have counters put on it, so its Servos are created
## unasked. Fabricator is a 1/1 costing {0} with fabricate 2; Shock, an instant costing {0},
## deals 2 damage to any target.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const PLUS_ONE := MmCounter.Kind.PLUS_ONE_PLUS_ONE
const NO_CARDS: Array[MmCardDefinition] = []


func test_yes_puts_the_counters_on_it_and_creates_no_servos() -> void:
	var engine: MmEngine = _hero_main([Scenario.fabricator()])
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Fabricator")), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var fabricator: int = Scenario.permanent_named(engine, engine.hero().id, "Fabricator")
	assert_eq(Scenario.counters_on(engine, fabricator, PLUS_ONE), 2)
	assert_eq(Scenario.pt(engine, fabricator), [3, 3])
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 0)


func test_no_creates_that_many_colorless_servo_artifact_creatures_instead() -> void:
	var engine: MmEngine = _hero_main([Scenario.fabricator()])
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Fabricator")), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var fabricator: int = Scenario.permanent_named(engine, engine.hero().id, "Fabricator")
	assert_eq(Scenario.counters_on(engine, fabricator, PLUS_ONE), 0)
	var servos: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(servos.size(), 2)
	var servo: MmCharacteristics = engine.game_state().characteristics_of(engine.game_state().object(servos[0]))
	assert_eq(servo.name, "Servo Token")
	assert_eq(servo.card_types, [MmCardTypes.CardType.ARTIFACT, MmCardTypes.CardType.CREATURE] as Array[MmCardTypes.CardType])
	assert_eq(servo.subtypes, ["Servo"] as Array[String])
	assert_eq(servo.colors, [] as Array[MmCardTypes.CardColor])
	assert_eq(Scenario.pt(engine, servos[0]), [1, 1])
	assert_eq(engine.game_state().object(servos[0]).controller_id, engine.hero().id)


func test_gone_before_it_resolves_its_servos_are_created_unasked() -> void:
	var engine: MmEngine = _hero_main([Scenario.fabricator(), Scenario.free_shock("Shock", 2)])
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Fabricator")), "")
	_pass_until_its_trigger_waits(engine)
	var fabricator: int = Scenario.permanent_named(engine, engine.hero().id, "Fabricator")

	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(fabricator)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Fabricator"), -1, "Shocked to death.")
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 2,
		"Autoplay says yes to a \"you may\", so the Servos came without one being asked.")


func test_each_instance_triggers_on_its_own() -> void:
	# CR 702.123b.
	var twice: MmCardDefinition = Scenario.fabricator("Fabricator", 1, [Scenario.fabricate(1)])
	var engine: MmEngine = _hero_main([twice])
	var triggered: int = Scenario.events_of(engine, AbilityTriggeredEvent).size()

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Fabricator")), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.events_of(engine, AbilityTriggeredEvent).size(), triggered + 2)
	assert_eq(Scenario.counters_on(engine, Scenario.permanent_named(engine, engine.hero().id, "Fabricator"), PLUS_ONE), 2,
		"Autoplay said yes to each.")


func test_copies_and_replays_answer_it_the_same_way() -> void:
	var setup: MmEncounterSetup = Scenario.combat_setup(NO_CARDS, NO_CARDS, [Scenario.fabricator()])
	var engine: MmEngine = Scenario.permanents_ready_with(setup, NO_CARDS, NO_CARDS, [Scenario.fabricator()], NO_CARDS,
		3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine)
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Fabricator")), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var replayed: MmEngine = MmEngine.replay(setup, engine.decision_log())

	assert_eq(replayed.fingerprint(), engine.fingerprint())
	assert_eq(Scenario.tokens_on_battlefield(replayed).size(), 2)


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_fabricate.tres"
	assert_eq(ResourceSaver.save(Scenario.fabricator("Fabricator", 3), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var fabricate: FabricateAbility = loaded.abilities[0] as FabricateAbility
	assert_not_null(fabricate)
	assert_eq(fabricate.count, 3)
	assert_eq(fabricate.servo.name, "Servo Token")
	assert_eq(fabricate.effects.size(), 2)
	var servos: CreateTokenEffect = (fabricate.effects[1] as IfEffect).effect as CreateTokenEffect
	assert_eq([servos.amount, servos.token.name], [3, "Servo Token"], "Its effects were saved as made.")
	DirAccess.remove_absolute(path)


## Plays on until the Fabricator has resolved and its trigger waits alone on the stack, with
## the Hero to act.
func _pass_until_its_trigger_waits(engine: MmEngine) -> void:
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		var stack: Array[MmGameObject] = running.game_state().stack.objects()
		return stack.size() == 1 and stack[0].ability != null and running.pending_decision() is PriorityDecision \
			and running.pending_decision().player_id == running.hero().id), "")


## The Hero in their main phase of Game Turn 3 holding [param hero_extras].
func _hero_main(hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var setup: MmEncounterSetup = Scenario.combat_setup(NO_CARDS, NO_CARDS, hero_extras)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, NO_CARDS, NO_CARDS, hero_extras, NO_CARDS,
		3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
