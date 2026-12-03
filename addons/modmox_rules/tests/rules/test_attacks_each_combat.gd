extends GutTest
## AttacksEachCombatAbility: "This creature attacks each combat if able." (CR 508.1d), a
## requirement on its controller's declaration of attackers. "If able" is the candidates
## themselves: a creature that is tapped, summoning sick or can't attack is never one, and
## nothing in the game makes attacking cost anything or limits creatures together.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_declaring_no_attackers_is_refused_while_it_can_attack() -> void:
	var engine: MmEngine = Scenario.combat_ready([_feral("Wolf"), Scenario.creature("Bear", 2, 2)], [])
	var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")
	var decision: DeclareAttackersDecision = engine.pending_decision() as DeclareAttackersDecision

	var error: String = Scenario.declare_attackers(engine, [])

	assert_not_null(decision)
	assert_eq(decision.required_ids, [wolf])
	assert_ne(error, "", "CR 508.1d: it attacks each combat if able.")
	assert_true(engine.pending_decision() is DeclareAttackersDecision, "The refused answer changes nothing.")


func test_it_attacks_alone_and_the_others_may_stay_home() -> void:
	var engine: MmEngine = Scenario.combat_ready([_feral("Wolf"), Scenario.creature("Bear", 2, 2)], [])
	var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")

	var error: String = Scenario.declare_attackers(engine, [wolf])

	assert_eq(error, "")
	assert_eq(engine.game_state().combat.attackers(engine.game_state()), [wolf], "The requirement is its own.")


func test_it_may_attack_beside_the_others() -> void:
	var engine: MmEngine = Scenario.combat_ready([_feral("Wolf"), Scenario.creature("Bear", 2, 2)], [])
	var hero_id: int = engine.hero().id
	var both: Array[int] = [Scenario.permanent_named(engine, hero_id, "Wolf"), Scenario.permanent_named(engine, hero_id, "Bear")]

	var error: String = Scenario.declare_attackers(engine, both)

	assert_eq(error, "")


func test_a_summoning_sick_creature_with_it_is_not_made_to_attack() -> void:
	var engine: MmEngine = Scenario.hero_main([Scenario.creature("Bear", 2, 2)], [_feral("Wolf")])
	assert_not_null(engine, "No seed gave the needed hands.")
	Scenario.cast_and_resolve(engine, "Wolf")
	Scenario.pass_until_step(engine, Step.DECLARE_ATTACKERS)
	var decision: DeclareAttackersDecision = engine.pending_decision() as DeclareAttackersDecision

	var error: String = Scenario.declare_attackers(engine, [])

	assert_not_null(decision)
	assert_eq(decision.required_ids, [] as Array[int], "CR 508.1d: it isn't able to (CR 302.6).")
	assert_eq(error, "")


func test_a_creature_that_also_cant_attack_is_not_made_to_attack() -> void:
	var torn: MmCardDefinition = Scenario.creature("Torn", 2, 2, [AttacksEachCombatAbility.new(), CantAttackAbility.new()])
	var engine: MmEngine = Scenario.combat_ready([torn, Scenario.creature("Bear", 2, 2)], [])
	var decision: DeclareAttackersDecision = engine.pending_decision() as DeclareAttackersDecision

	var error: String = Scenario.declare_attackers(engine, [])

	assert_not_null(decision)
	assert_eq(decision.required_ids, [] as Array[int], "CR 508.1d: a restriction is never broken to obey a requirement.")
	assert_eq(error, "")


func test_a_modification_that_adds_it_makes_the_creature_attack() -> void:
	# Feral's Augmentation, as a Run Card carries it (ADR 0004).
	var run_card: MmRunCard = MmRunCard.new()
	run_card.base = Scenario.creature("Wolf", 2, 2)
	var gains: AddAbilityModification = AddAbilityModification.new()
	gains.ability = AttacksEachCombatAbility.new()
	run_card.modifications.append(gains)
	var engine: MmEngine = Scenario.combat_ready([run_card.flatten(), Scenario.creature("Bear", 2, 2)], [])

	var error: String = Scenario.declare_attackers(engine, [])

	assert_ne(error, "", "CR 508.1d: it attacks each combat if able.")


## A 2/2 costing {0} with "This creature attacks each combat if able."
func _feral(card_name: String) -> MmCardDefinition:
	return Scenario.creature(card_name, 2, 2, [AttacksEachCombatAbility.new()])
