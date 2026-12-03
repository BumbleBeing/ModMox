extends GutTest
## "Remove a +1/+1 counter from a creature you control", as Bolrac-Clan Crusher's cost says
## (engine ADR 0076's addendum): an Agent takes the counter from the creature it misses least
## afterward. FULL simulates each; CHEAP never takes it from a creature it would kill, and
## otherwise from its least valuable. Crusher is a 4/4 costing {0}: "{T}, Remove a +1/+1
## counter from a creature you control: This creature deals 2 damage to any target." Husk is a
## 0/0 and Ox a 3/3, each costing {0} and entering with a +1/+1 counter.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_it_takes_the_counter_from_the_ox_rather_than_kill_its_husk() -> void:
	var husk_dies: Array[MmCardDefinition] = [_crusher(), _with_a_counter("Husk", 0), _with_a_counter("Ox", 3)]
	var engine: MmEngine = Scenario.hero_main(husk_dies, [], [Scenario.creature("Bear", 2, 2)])
	assert_not_null(engine, "No seed gave the needed board.")
	var crusher: int = Scenario.permanent_named(engine, engine.hero().id, "Crusher")
	var bear: int = Scenario.permanent_named(engine, engine.villain().id, "Bear")
	var ox: int = Scenario.permanent_named(engine, engine.hero().id, "Ox")
	assert_eq(Scenario.activate(engine, crusher, [MmReference.to_object(bear)]), "")
	assert_true(engine.pending_decision() is ChoosePermanentsDecision)

	assert_eq(AiScenario.ask(engine, AiAgent.new()), [ox])
	assert_eq(AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.CHEAP)), [ox],
		"Its Husk, worth less, would die without the counter.")


func _crusher() -> MmCardDefinition:
	var remove: RemoveCountersCost = RemoveCountersCost.new()
	remove.filter = Scenario.all_of([Scenario.of_type(MmCardTypes.CardType.CREATURE), ControlledByFilter.new()])
	var costs: Array[MmCost] = [TapCost.new(), remove]
	var effects: Array[MmEffect] = [Scenario.deal_damage(2, Scenario.targeted(0))]
	var targets: Array[TargetRequirement] = [Scenario.any_target()]
	return Scenario.creature("Crusher", 4, 4, [Scenario.activated(Scenario.mana_cost(0), costs, effects, targets)])


func _with_a_counter(card_name: String, size: int) -> MmCardDefinition:
	return Scenario.creature(card_name, size, size, [Scenario.enters_with_counters(Scenario.constant(1))])
