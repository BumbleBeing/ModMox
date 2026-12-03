extends GutTest
## Abilities that count what happened this turn: the permanents a player sacrificed (engine
## ADR 0095's second addendum) and the spells they cast (its third). Neither needs a Timing
## Tag of its own: an ability with a sacrifice for its cost is weighed whenever it is
## offered, and the simulation sees a creature about to be destroyed as worth nothing more.
## Skinripper is a 3/2 costing {0} with Sawblade Skinripper's second ability at {0}: "{0},
## Sacrifice another creature or enchantment: Put a +1/+1 counter on this creature."
## Summons is an enchantment costing {0} with Reverberating Summons's first ability: "At the
## beginning of each combat, if you've cast two or more spells this turn, this enchantment
## becomes a 3/3 Monk creature with haste in addition to its other types until end of turn."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Step := MmTurn.Step


func test_it_sacrifices_a_creature_about_to_be_destroyed_for_a_counter() -> void:
	var engine: MmEngine = _murder_ready()
	var bear: int = Scenario.permanent_named(engine, engine.villain().id, "Bear")
	var skinripper: int = Scenario.permanent_named(engine, engine.villain().id, "Skinripper")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Murder"), [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.pass_priority(engine), "")
	var agent: AiAgent = AiAgent.new()

	var answer: int = AiScenario.ask(engine, agent)

	var action: ActivateAbilityAction = AiScenario.action_at(engine, answer) as ActivateAbilityAction
	assert_not_null(action, "It sacrifices in answer to the Murder rather than let it resolve.")
	if action == null:
		return
	assert_eq(action.object_id, skinripper)
	assert_eq(engine.submit(answer), "")
	assert_eq(AiScenario.let_answer(engine, agent), "", "The Bear, the one creature it may sacrifice.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.counters_on(engine, skinripper, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1)
	assert_eq(engine.villain().permanents_sacrificed_this_turn, 1)


func test_it_keeps_a_creature_no_spell_threatens() -> void:
	var engine: MmEngine = _murder_ready()
	assert_eq(AiScenario.pass_to(engine, engine.villain().id, PriorityDecision), "")

	var answer: int = AiScenario.ask(engine, AiAgent.new())

	assert_true(AiScenario.action_at(engine, answer) is PassAction, "A 2/2 is worth more than a +1/+1 counter.")


func test_it_casts_two_spells_before_combat_and_attacks_with_the_monk() -> void:
	# The hand holds every copy the cycled deck dealt, more Summonses among them.
	var engine: MmEngine = AiScenario.ready_with([Scenario.summons()], [], [_feast("Feast"), _feast("Second Feast")])
	assert_not_null(engine, "No seed gave the needed hand.")
	var summons: int = Scenario.permanent_named(engine, engine.hero().id, "Summons")
	var life: int = engine.villain().life
	var agent: AiAgent = AiAgent.new()

	for _answer: int in 60:
		var decision: MmPendingDecision = engine.pending_decision()
		if decision == null or engine.game_state().step == Step.END:
			break
		assert_eq(AiScenario.let_answer(engine, agent) if decision.player_id == engine.hero().id
			else engine.submit(Scenario.default_answer(decision)), "")

	assert_gt(engine.hero().spells_cast_this_turn, 1, "Two spells or more before combat.")
	assert_gt(Scenario.triggers_of(engine, "Summons"), 0, "It became a Monk as combat began.")
	assert_true(Scenario.now(engine, summons).has_card_type(MmCardTypes.CardType.CREATURE))
	assert_lte(engine.villain().life, life - 3, "The Monk attacked.")


# --- Helpers ---------------------------------------------------------------------------


## The Hero in their main phase of Game Turn 3 holding a Murder, an instant costing {0}:
## "Destroy target creature.", their deck otherwise Forests, so a sampled future is not all
## Murders; the Villain has a Skinripper and a 2/2 Bear cast on Game Turn 2.
func _murder_ready() -> MmEngine:
	var murder: MmCardDefinition = Scenario.free_destroy("Murder")
	var villains: Array[MmCardDefinition] = [_skinripper(), Scenario.creature("Bear", 2, 2)]
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.deck_of(Scenario.basic_land("Forest"), 34, murder, 6),
		Scenario.cycled(villains))
	var engine: MmEngine = Scenario.permanents_ready_with(setup, [] as Array[MmCardDefinition], villains, [murder],
		[] as Array[MmCardDefinition], 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed board.")
	return engine


## A sorcery costing {0}: "You gain 3 life."
func _feast(card_name: String) -> MmCardDefinition:
	return Scenario.sorcery(card_name, Scenario.mana_cost(0), [], [Scenario.gain_life(3, Scenario.you())])


## A 3/2 costing {0} with "{0}, Sacrifice another creature or enchantment: Put a +1/+1
## counter on this creature."
func _skinripper() -> MmCardDefinition:
	var another: AllOfFilter = Scenario.all_of([Scenario.any_of([Scenario.of_type(MmCardTypes.CardType.CREATURE),
		Scenario.of_type(MmCardTypes.CardType.ENCHANTMENT)]), Scenario.is_not(IsSourceFilter.new())])
	var counter: PutCountersEffect = Scenario.put_counters(MmCounter.Kind.PLUS_ONE_PLUS_ONE, 1, SourceSelection.new())
	return Scenario.creature("Skinripper", 3, 2, [Scenario.activated(Scenario.mana_cost(0),
		[Scenario.sacrifice_permanents(1, another)], [counter])])

