extends GutTest
## The Combat Oracle expects the other player to answer blocks with the activated abilities
## they have on the battlefield (ADR 0020's addendum of 2026-12-14): each fight is played
## again with each ability activated once and as often as it can be, aimed at the fight, and
## the outcome worst for the AI counts.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Step := MmTurn.Step


func test_does_not_block_an_attacker_whose_ability_would_kill_the_blocker_and_save_it() -> void:
	# Anointed Chorister's {4}{W}: +3/+3 makes it a 4/4, which kills a 3/4 and survives it.
	var engine: MmEngine = _villain_to_block(_chorister(), _cathedral(5), _guard())
	assert_not_null(engine)

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [])


func test_blocks_an_attacker_whose_ability_its_controller_cannot_pay_for() -> void:
	var engine: MmEngine = _villain_to_block(_chorister(), _cathedral(4), _guard())
	assert_not_null(engine)

	assert_eq(AiScenario.ask(engine, AiAgent.new()).size(), 1, "Four mana can't pay {4}{W}, and a 1/1 dies.")


func test_does_not_block_an_attacker_whose_ability_pumps_it_again_and_again_past_the_blocker() -> void:
	# Frozen Shade's {B}: +1/+1, four times, makes it a 4/5, which kills a Hill Giant and survives it.
	var engine: MmEngine = _villain_to_block(AiScenario.free_alpha("frozen_shade"), _bog(4), AiScenario.free_alpha("hill_giant"))
	assert_not_null(engine)

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [])


func test_blocks_an_attacker_its_ability_cannot_pump_past_the_blocker() -> void:
	var engine: MmEngine = _villain_to_block(AiScenario.free_alpha("frozen_shade"), _bog(2), AiScenario.free_alpha("hill_giant"))
	assert_not_null(engine)

	assert_eq(AiScenario.ask(engine, AiAgent.new()).size(), 1, "Two pumps make a 2/3, which the Giant kills.")


func test_a_difficulty_can_turn_off_expecting_activations_in_combat() -> void:
	var engine: MmEngine = _villain_to_block(_chorister(), _cathedral(5), _guard())
	assert_not_null(engine)
	var difficulty: AiDifficulty = AiDifficulty.normal()
	difficulty.expects_activations_in_combat = false

	assert_eq(AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.FULL, difficulty)).size(), 1)


func test_does_not_attack_into_a_blocker_whose_ability_would_kill_the_attacker_and_save_it() -> void:
	var engine: MmEngine = _villain_to_attack(_chorister(), _cathedral(5), _guard())
	assert_not_null(engine)

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [], "A Chorister made a 4/4 would block the 3/4 and kill it.")


func test_attacks_past_a_blocker_whose_ability_its_controller_cannot_pay_for() -> void:
	var engine: MmEngine = _villain_to_attack(_chorister(), _cathedral(4), _guard())
	assert_not_null(engine)

	assert_eq(AiScenario.ask(engine, AiAgent.new()).size(), 1)


func test_does_not_block_when_an_ability_aimed_at_the_attacker_would_save_it() -> void:
	# Samite Healer prevents 1 damage to the Bears, which then survive the Scout and kill it.
	# Left alone, the Hero's CHEAP Agent would shield the Angel, its most valuable creature.
	var bears: MmCardDefinition = AiScenario.free_alpha("grizzly_bears")
	var hero: Array[MmCardDefinition] = [bears, AiScenario.free_alpha("samite_healer"), AiScenario.free_alpha("serra_angel")]
	var engine: MmEngine = AiScenario.ready_with(hero, [Scenario.creature("Scout", 2, 1)], [], [], Step.DECLARE_ATTACKERS)
	assert_not_null(engine)
	engine.submit([Scenario.permanent_named(engine, engine.hero().id, bears.name)])
	Scenario.pass_to_blockers(engine)

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [], "The Bears and the Scout would trade but for the Healer.")


func _chorister() -> MmCardDefinition:
	var authored: MmCardDefinition = load("res://content/cards/core_set_2021/anointed_chorister.card") as MmCardDefinition
	return Scenario.free_copy(authored)


func _guard() -> MmCardDefinition:
	return Scenario.creature("Guard", 3, 4)


## A land that taps for [param amount] white mana at once.
func _cathedral(amount: int) -> MmCardDefinition:
	return Scenario.mana_land("Cathedral", MmMana.Type.WHITE, amount)


## A land that taps for [param amount] black mana at once.
func _bog(amount: int) -> MmCardDefinition:
	return Scenario.mana_land("Bog", MmMana.Type.BLACK, amount)


## The Hero's [param attacker], with [param land] played, attacks the Villain's
## [param blocker], and the Villain must declare blockers.
func _villain_to_block(attacker: MmCardDefinition, land: MmCardDefinition, blocker: MmCardDefinition) -> MmEngine:
	var engine: MmEngine = AiScenario.ready_with([attacker], [blocker], [land])
	if engine == null or Scenario.play_first_land(engine) == -1:
		return null
	Scenario.pass_until_step(engine, Step.DECLARE_ATTACKERS)
	engine.submit([Scenario.permanent_named(engine, engine.hero().id, attacker.name)])
	Scenario.pass_to_blockers(engine)
	return engine


## The Villain must declare attackers on Game Turn 4, its [param attacker] facing the
## Hero's untapped [param blocker] and the Hero's untapped [param land].
func _villain_to_attack(blocker: MmCardDefinition, land: MmCardDefinition, attacker: MmCardDefinition) -> MmEngine:
	var engine: MmEngine = AiScenario.ready_with([blocker], [attacker], [land])
	if engine == null or Scenario.play_first_land(engine) == -1:
		return null
	if Scenario.play_until_step(engine, 4, Step.DECLARE_ATTACKERS) != "" \
			or not engine.pending_decision() is DeclareAttackersDecision:
		return null
	return engine
