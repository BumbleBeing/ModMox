extends GutTest
## The Agent plays the primitives Voltage Surge, Cinderclasm, Otherworldly Outburst and Deem
## Worthy brought, as it plays any other card, from what simulation sees: a kicked cast is
## another cast from the hand (engine ADR 0086's third addendum), a delayed "dies this turn"
## trigger makes its token in the rollout that kills the creature (engine ADR 0103's
## addendum), and "When you cycle this card" triggers as the cycling cost is paid (engine ADR
## 0059's addendum).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Step := MmTurn.Step


func test_it_kicks_a_sweeper_when_only_the_kicked_damage_kills() -> void:
	# Cinder: 1 damage to each creature, or 2 kicked; the Villain's Bears are 2/2.
	var engine: MmEngine = AiScenario.ready_with([_mana_rock()], [Scenario.creature("Bear", 2, 2), Scenario.creature("Bear", 2, 2)],
		[_cinder()], [], Step.POSTCOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed board.")

	var answer: int = AiScenario.ask(engine, AiAgent.new())

	var cast: CastSpellAction = AiScenario.action_at(engine, answer) as CastSpellAction
	assert_not_null(cast, "It casts a Cinder.")
	if cast != null:
		assert_true(cast.is_for_other_additional_cost, "Kicked, it kills both Bears.")


func test_it_pumps_a_chump_blocker_to_get_the_token_when_it_dies() -> void:
	# A +1/+0 changes nothing for a 2/2 blocking a 5/5; the Horror it leaves behind does.
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Wurm", 5, 5)], [Scenario.creature("Bear", 2, 2)], [],
		[_outburst()], Step.DECLARE_ATTACKERS)
	assert_not_null(engine, "No seed gave the needed board.")
	var wurm: int = Scenario.permanent_named(engine, engine.hero().id, "Wurm")
	var bear: int = Scenario.permanent_named(engine, engine.villain().id, "Bear")
	assert_eq(Scenario.declare_attackers(engine, [wurm]), "")
	assert_eq(AiScenario.pass_to(engine, engine.villain().id, DeclareBlockersDecision), "")
	assert_eq(Scenario.declare_blockers(engine, [[bear, wurm]]), "")
	Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.game_state().step == Step.DECLARE_BLOCKERS and running.pending_decision() is PriorityDecision \
			and running.pending_decision().player_id == running.villain().id)
	var agent: AiAgent = AiAgent.new()

	var play: int = AiScenario.ask(engine, agent)

	assert_eq(AiScenario.cast_name(engine, play), "Outburst")
	engine.submit(play)
	assert_eq(AiScenario.chosen_target(engine, AiScenario.ask(engine, agent)).id, bear)


func test_it_cycles_in_the_other_players_end_step_and_aims_the_trigger_at_a_creature_it_kills() -> void:
	# Cycling is SPARE_MANA (ADR 0059): considered in the other player's end step, where the
	# trigger's 2 damage is worth the Lion.
	var engine: MmEngine = AiScenario.ready_with([], [Scenario.creature("Lion", 2, 1)], [_worthy()], [], Step.POSTCOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed board.")
	var lion: int = Scenario.permanent_named(engine, engine.villain().id, "Lion")
	assert_eq(Scenario.play_until_step(engine, 4, Step.END), "")
	assert_eq(AiScenario.pass_to(engine, engine.hero().id, PriorityDecision), "")
	var agent: AiAgent = AiAgent.new()

	var play: int = AiScenario.ask(engine, agent)

	assert_true(AiScenario.action_at(engine, play) is ActivateAbilityAction, "It cycles Worthy.")
	engine.submit(play)
	assert_eq(AiScenario.pass_to(engine, engine.hero().id, ChooseTargetDecision), "")
	assert_eq(AiScenario.chosen_target(engine, AiScenario.ask(engine, agent)).id, lion)
	engine.submit(AiScenario.ask(engine, agent))
	assert_eq(AiScenario.pass_to(engine, engine.hero().id, ChooseYesOrNoDecision), "")
	assert_eq(AiScenario.ask(engine, agent), ChooseYesOrNoDecision.Choice.YES)


## An instant costing {0}: "Kicker {1}. Cinder deals 1 damage to each creature. If it was
## kicked, it deals 2 damage to each creature instead."
func _cinder() -> MmCardDefinition:
	var each: EachSelection = EachSelection.new()
	each.filter = Scenario.of_type(MmCardTypes.CardType.CREATURE)
	var damage: InsteadEffect = Scenario.instead(Scenario.additional_cost_paid(), Scenario.deal_damage(1, each),
		Scenario.deal_damage(2, each))
	var definition: MmCardDefinition = Scenario.instant("Cinder", Scenario.mana_cost(0), [], [damage])
	definition.abilities.append(Scenario.kicker(Scenario.mana_cost(1)))
	return definition


## An instant costing {0}: "Target creature gets +1/+0 until end of turn. When that creature
## dies this turn, create a 3/2 colorless Eldrazi Horror creature token."
func _outburst() -> MmCardDefinition:
	var horror: MmCardDefinition = Scenario.token(3, 2, [], ["Eldrazi", "Horror"])
	return Scenario.instant("Outburst", Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))],
		[Scenario.until_end_of_turn(Scenario.modify_pt(1, 0, Scenario.targeted(0))),
			Scenario.when_dies_this_turn(Scenario.targeted(0), [Scenario.create_tokens(horror)])])


## An instant costing {9}, more than the Hero has, "Worthy deals 7 damage to target creature",
## with cycling {0} and "When you cycle this card, you may have it deal 2 damage to target
## creature."
func _worthy() -> MmCardDefinition:
	var creature: TargetRequirement = Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))
	var definition: MmCardDefinition = Scenario.instant("Worthy", Scenario.mana_cost(9), [creature],
		[Scenario.deal_damage(7, Scenario.targeted(0))])
	definition.abilities.append(Scenario.cycling(Scenario.mana_cost(0)))
	definition.abilities.append(Scenario.when_you_cycle([Scenario.may(Scenario.deal_damage(2, Scenario.targeted(0)))],
		[Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))]))
	return definition


## An artifact costing {0}: "{T}: Add {W}{W}{W}."
func _mana_rock() -> MmCardDefinition:
	return Scenario.artifact("Mana Rock", [Scenario.tap_for_mana(MmMana.Type.WHITE, 3)])
