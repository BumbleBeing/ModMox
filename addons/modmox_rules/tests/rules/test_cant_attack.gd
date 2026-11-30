extends GutTest
## CantAttackAbility: "This creature can't attack." (CR 508.1a), a restriction on its
## controller's declaration of attackers, as defender is, though it is no keyword. Cooped Up
## gives it to what it enchants with CantBlockAbility: "Enchanted creature can't attack or
## block."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const CardType := MmCardTypes.CardType


func test_a_creature_that_cant_attack_is_never_offered_as_an_attacker() -> void:
	var engine: MmEngine = Scenario.combat_ready([_pacified(), Scenario.creature("Bear", 2, 2)], [])
	var hero_id: int = engine.hero().id
	var decision: DeclareAttackersDecision = engine.pending_decision() as DeclareAttackersDecision
	var pacified: int = Scenario.permanent_named(engine, hero_id, "Pacified")

	var error: String = Scenario.declare_attackers(engine, [pacified])

	assert_not_null(decision)
	assert_true(decision.candidate_ids.has(Scenario.permanent_named(engine, hero_id, "Bear")))
	assert_false(decision.candidate_ids.has(pacified), "CR 508.1a: it can't attack.")
	assert_ne(error, "", "Declaring it anyway is refused.")


func test_an_enchanted_creature_of_cooped_up_cant_attack() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2), Scenario.creature("Cub", 1, 1)], [], [_cooped_up()])
	var hero_id: int = engine.hero().id
	var bear: int = Scenario.permanent_named(engine, hero_id, "Bear")
	Scenario.cast_and_resolve(engine, "Cooped Up", [MmReference.to_object(bear)])

	Scenario.pass_until_step(engine, Step.DECLARE_ATTACKERS)

	var decision: DeclareAttackersDecision = engine.pending_decision() as DeclareAttackersDecision
	assert_not_null(decision)
	assert_false(decision.candidate_ids.has(bear), "Enchanted creature can't attack.")
	assert_true(decision.candidate_ids.has(Scenario.permanent_named(engine, hero_id, "Cub")))


func test_an_enchanted_creature_of_cooped_up_cant_block() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [Scenario.creature("Rival", 3, 3)], [_cooped_up()])
	var rival: int = Scenario.permanent_named(engine, engine.villain().id, "Rival")
	Scenario.cast_and_resolve(engine, "Cooped Up", [MmReference.to_object(rival)])
	Scenario.pass_until_step(engine, Step.DECLARE_ATTACKERS)
	Scenario.declare_attackers(engine, [Scenario.permanent_named(engine, engine.hero().id, "Bear")])

	Scenario.pass_to_blockers(engine)

	var blockers: DeclareBlockersDecision = engine.pending_decision() as DeclareBlockersDecision
	assert_true(blockers == null or not blockers.candidate_blocker_ids.has(rival), "Enchanted creature can't block.")


func test_losing_all_abilities_lets_it_attack() -> void:
	var hush: MmCardDefinition = Scenario.creature_spell_until_end_of_turn("Hush", Scenario.lose_all_abilities(Scenario.targeted(0)))
	var engine: MmEngine = _hero_main([_pacified(), Scenario.creature("Bear", 2, 2)], [], [hush])
	var pacified: int = Scenario.permanent_named(engine, engine.hero().id, "Pacified")
	Scenario.cast_and_resolve(engine, "Hush", [MmReference.to_object(pacified)])

	Scenario.pass_until_step(engine, Step.DECLARE_ATTACKERS)

	var decision: DeclareAttackersDecision = engine.pending_decision() as DeclareAttackersDecision
	assert_not_null(decision)
	assert_true(decision.candidate_ids.has(pacified), "It is an ability, so it is lost with the rest (CR 613.1f).")


## A 2/2 costing {0} with "This creature can't attack."
func _pacified() -> MmCardDefinition:
	return Scenario.creature("Pacified", 2, 2, [CantAttackAbility.new()])


## Cooped Up's first two abilities on an Aura costing {0}: "Enchant creature" and "Enchanted
## creature can't attack or block."
func _cooped_up() -> MmCardDefinition:
	var cooped: GainAbilitiesContinuousEffect = Scenario.gain_abilities([CantAttackAbility.new(), CantBlockAbility.new()],
		Scenario.attached())
	return Scenario.aura("Cooped Up", Scenario.of_type(CardType.CREATURE), [Scenario.continuous_static([cooped])])


func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents, hero_extras)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, hero_extras, no_cards, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
