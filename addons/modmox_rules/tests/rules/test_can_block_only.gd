extends GutTest
## "This creature can block only creatures with flying." (CR 509.1b), as the Drone token
## Station Monitor creates has: a restriction on its own blocks, asked as blockers are
## declared. Watch is a 1/1 flyer with it; Bird a 1/1 flyer; Bear a 2/2.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_it_can_block_a_creature_with_flying_but_not_one_without() -> void:
	var engine: MmEngine = Scenario.combat_ready([_bird(), _bear()], [_watch()])
	var bird: int = Scenario.permanent_named(engine, engine.hero().id, "Bird")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var watch: int = Scenario.permanent_named(engine, engine.villain().id, "Watch")
	Scenario.declare_attackers(engine, [bird, bear])

	assert_eq(Scenario.pass_to_blockers(engine), "")

	var decision: DeclareBlockersDecision = engine.pending_decision() as DeclareBlockersDecision
	assert_eq(decision.blockable_by_blocker[watch], [bird])
	var before: String = engine.fingerprint()
	assert_ne(engine.submit([[watch, bear]]), "")
	assert_eq(engine.fingerprint(), before)
	assert_eq(engine.submit([[watch, bird]]), "")


func test_against_creatures_without_flying_it_is_offered_no_block() -> void:
	var engine: MmEngine = Scenario.combat_ready([_bear()], [_watch()])
	Scenario.declare_attackers(engine, [Scenario.permanent_named(engine, engine.hero().id, "Bear")])

	Scenario.pass_until_step(engine, Step.DECLARE_BLOCKERS)

	assert_true(engine.pending_decision() is PriorityDecision, "The Watch can block only flyers.")
	Scenario.pass_until_step(engine, Step.END_OF_COMBAT)
	assert_eq(engine.villain().life, 18)


## A 1/1 with flying and "This creature can block only creatures with flying."
func _watch() -> MmCardDefinition:
	return Scenario.creature("Watch", 1, 1, [FlyingAbility.new(), Scenario.can_block_only(Scenario.creatures_with(FlyingAbility))])


func _bird() -> MmCardDefinition:
	return Scenario.creature("Bird", 1, 1, [FlyingAbility.new()])


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2)
