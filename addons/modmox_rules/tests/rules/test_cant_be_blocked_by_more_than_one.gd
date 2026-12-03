extends GutTest
## "This creature can't be blocked by more than one creature", as Wolfrider's Saddle gives
## (CR 509.1b, engine ADR 0118): a restriction on the whole declaration of blockers, as
## menace's is, checked once every block is made. Rider is a 3/3 with it.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_one_blocker_may_block_it_and_two_may_not() -> void:
	var engine: MmEngine = _blockers_ready([_rider()], [_bear(), _bear()])
	var rider: int = Scenario.permanent_named(engine, engine.hero().id, "Rider")
	var bears: Array[int] = Scenario.permanents_named(engine, engine.villain().id, "Bear")

	var decision: DeclareBlockersDecision = engine.pending_decision() as DeclareBlockersDecision
	assert_eq(decision.most_blockers_of(rider), 1)
	var before: String = engine.fingerprint()
	assert_ne(engine.submit([[bears[0], rider], [bears[1], rider]]), "", "Not by two.")
	assert_eq(engine.fingerprint(), before, "A refused answer changes nothing.")
	assert_eq(engine.submit([[bears[0], rider]]), "", "By one.")


func test_two_blockers_may_still_block_two_attackers_one_each() -> void:
	var engine: MmEngine = _blockers_ready([_rider("Rider"), _rider("Raider")], [_bear(), _bear()])
	var rider: int = Scenario.permanent_named(engine, engine.hero().id, "Rider")
	var raider: int = Scenario.permanent_named(engine, engine.hero().id, "Raider")
	var bears: Array[int] = Scenario.permanents_named(engine, engine.villain().id, "Bear")

	assert_eq(engine.submit([[bears[0], rider], [bears[1], raider]]), "")


func test_without_it_two_may_block_one_attacker() -> void:
	var engine: MmEngine = _blockers_ready([Scenario.creature("Rider", 3, 3)], [_bear(), _bear()])
	var rider: int = Scenario.permanent_named(engine, engine.hero().id, "Rider")
	var bears: Array[int] = Scenario.permanents_named(engine, engine.villain().id, "Bear")

	assert_eq((engine.pending_decision() as DeclareBlockersDecision).most_blockers_of(rider), 2,
		"Any number: as many as could block.")
	assert_eq(engine.submit([[bears[0], rider], [bears[1], rider]]), "")


func test_with_menace_too_nothing_can_block_it() -> void:
	# CR 509.1b: no number of blockers is both two or more and no more than one.
	var both: Array[MmAbility] = [CantBeBlockedByMoreThanOneAbility.new(), MenaceAbility.new()]
	var engine: MmEngine = Scenario.combat_ready([Scenario.creature("Rider", 3, 3, both)], [_bear(), _bear()])
	Scenario.declare_attackers(engine, [Scenario.permanent_named(engine, engine.hero().id, "Rider")])

	Scenario.pass_until_step(engine, Step.DECLARE_BLOCKERS)

	assert_true(engine.pending_decision() is PriorityDecision, "No blockers to declare.")
	Scenario.pass_until_step(engine, Step.END_OF_COMBAT)
	assert_eq(engine.villain().life, 17)


func test_an_equipment_gives_it_to_the_equipped_creature() -> void:
	# "Equipped creature can't be blocked by more than one creature.", for {0} here.
	var given: Array[MmAbility] = [CantBeBlockedByMoreThanOneAbility.new()]
	var saddle: MmCardDefinition = Scenario.artifact("Saddle", [
		Scenario.continuous_static([Scenario.gain_abilities(given, Scenario.attached())]),
		Scenario.equip(Scenario.mana_cost(0))])
	saddle.subtypes = ["Equipment"]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.hero_main([Scenario.creature("Rider", 3, 3), saddle], no_cards, [_bear(), _bear()])
	assert_not_null(engine, "No seed gave the needed hands.")
	var rider: int = Scenario.permanent_named(engine, engine.hero().id, "Rider")
	assert_eq(Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, engine.hero().id, "Saddle"), rider), "")
	Scenario.pass_until_step(engine, Step.DECLARE_ATTACKERS)
	assert_eq(Scenario.declare_attackers(engine, [rider]), "")
	assert_eq(Scenario.pass_to_blockers(engine), "")
	var bears: Array[int] = Scenario.permanents_named(engine, engine.villain().id, "Bear")

	assert_ne(engine.submit([[bears[0], rider], [bears[1], rider]]), "")
	assert_eq(engine.submit([[bears[0], rider]]), "")


# --- Helpers ---------------------------------------------------------------------------


## A 3/3 that can't be blocked by more than one creature.
func _rider(card_name: String = "Rider") -> MmCardDefinition:
	var abilities: Array[MmAbility] = [CantBeBlockedByMoreThanOneAbility.new()]
	return Scenario.creature(card_name, 3, 3, abilities)


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2)


## [param hero_permanents] and [param villain_permanents] on the battlefield, every creature
## of the Hero's attacking, and the Villain's blockers decision pending.
func _blockers_ready(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.combat_ready(hero_permanents, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	var attackers: Array[int] = []
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		if permanent.controller_id == engine.hero().id:
			attackers.append(permanent.id)
	assert_eq(Scenario.declare_attackers(engine, attackers), "")
	assert_eq(Scenario.pass_to_blockers(engine), "")
	return engine
