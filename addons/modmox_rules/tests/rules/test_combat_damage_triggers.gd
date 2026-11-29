extends GutTest
## "Whenever [filter] deals combat damage to a player" (DealsCombatDamageTrigger, CR 510.2,
## 603.2), as Briar Hydra's: each source deals its combat damage to each recipient in one
## event, so a creature triggers it once in each combat damage step it damages the player in.
## Prevented damage is never dealt (CR 615.1), and noncombat damage is not combat damage.
## Watcher is a 2/2 costing {0} with "Whenever this creature deals combat damage to a player,
## you gain 1 life", then any other abilities.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_an_unblocked_attacker_triggers_it_once() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.damage_watcher()], [])
	var watcher: int = Scenario.permanent_named(engine, engine.hero().id, "Watcher")
	Scenario.declare_attackers(engine, [watcher])

	Scenario.pass_until_step(engine, Step.END_OF_COMBAT)

	assert_eq(engine.villain().life, 18)
	assert_eq(_triggers(engine), 1)
	assert_eq(engine.hero().life, 21)
	var triggered: AbilityTriggeredEvent = Scenario.events_of(engine, AbilityTriggeredEvent)[0] as AbilityTriggeredEvent
	assert_eq(triggered.pending.triggering_object_id, watcher, "\"That creature\" is the source.")


func test_a_blocked_attacker_without_trample_triggers_nothing() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.damage_watcher()], [Scenario.creature("Wall", 0, 4)])
	var watcher: int = Scenario.permanent_named(engine, engine.hero().id, "Watcher")
	Scenario.declare_attackers(engine, [watcher])
	Scenario.pass_to_blockers(engine)
	Scenario.declare_blockers(engine, [[Scenario.permanent_named(engine, engine.villain().id, "Wall"), watcher]])

	Scenario.pass_until_step(engine, Step.END_OF_COMBAT)

	assert_eq(Scenario.damage_on(engine, Scenario.permanent_named(engine, engine.villain().id, "Wall")), 2)
	assert_eq(_triggers(engine), 0, "Combat damage to a creature is not to a player.")


func test_trample_over_a_blocker_triggers_it_once() -> void:
	var engine: MmEngine = Scenario.combat_ready([_trampler()], [Scenario.creature("Elf", 1, 1)])
	var watcher: int = Scenario.permanent_named(engine, engine.hero().id, "Watcher")
	Scenario.declare_attackers(engine, [watcher])
	Scenario.pass_to_blockers(engine)
	Scenario.declare_blockers(engine, [[Scenario.permanent_named(engine, engine.villain().id, "Elf"), watcher]])
	Scenario.pass_until_step(engine, Step.COMBAT_DAMAGE)
	assert_true(engine.pending_decision() is DivideCombatDamageDecision)

	assert_eq(engine.submit([1, 2]), "", "Lethal to the Elf, the rest to the Villain.")
	Scenario.pass_until_step(engine, Step.END_OF_COMBAT)

	assert_eq(engine.villain().life, 18)
	assert_eq(_triggers(engine), 1, "Its damage to the Elf triggers nothing.")


func test_double_strike_triggers_it_in_each_combat_damage_step() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.damage_watcher("Watcher", [DoubleStrikeAbility.new()])], [])
	Scenario.declare_attackers(engine, [Scenario.permanent_named(engine, engine.hero().id, "Watcher")])

	Scenario.pass_until_step(engine, Step.END_OF_COMBAT)

	assert_eq(engine.villain().life, 16)
	assert_eq(_triggers(engine), 2, "CR 510.4: once in each combat damage step.")


func test_combat_damage_all_prevented_triggers_nothing() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.damage_watcher()], [], [Scenario.free_fog("Fog")])
	Scenario.declare_attackers(engine, [Scenario.permanent_named(engine, engine.hero().id, "Watcher")])
	assert_eq(Scenario.cast_and_resolve(engine, "Fog"), "")

	Scenario.pass_until_step(engine, Step.END_OF_COMBAT)

	assert_eq(engine.villain().life, 20)
	assert_eq(_triggers(engine), 0, "CR 615.1: prevented damage is never dealt.")


func test_noncombat_damage_to_a_player_triggers_nothing() -> void:
	var ping: ActivatedAbility = Scenario.activated(Scenario.mana_cost(0), [] as Array[MmCost],
		[Scenario.deal_damage(1, EachOpponentSelection.new())])
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup([Scenario.damage_watcher("Watcher", [ping])], []),
		[Scenario.damage_watcher("Watcher", [ping])], [] as Array[MmCardDefinition], [] as Array[MmCardDefinition],
		[] as Array[MmCardDefinition], 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.activate(engine, Scenario.permanent_named(engine, engine.hero().id, "Watcher")), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, 19, "The Watcher dealt it.")
	assert_eq(_triggers(engine), 0)


func test_another_creature_dealing_combat_damage_triggers_only_a_watcher_of_it() -> void:
	var engine: MmEngine = Scenario.combat_ready([Scenario.damage_watcher(), Scenario.creature("Bear", 2, 2)], [])

	Scenario.declare_attackers(engine, [Scenario.permanent_named(engine, engine.hero().id, "Bear")])
	Scenario.pass_until_step(engine, Step.END_OF_COMBAT)

	assert_eq(engine.villain().life, 18)
	assert_eq(_triggers(engine), 0, "\"This creature\" did not deal it.")


## A Watcher with trample, as a 3/3.
func _trampler() -> MmCardDefinition:
	var trampler: MmCardDefinition = Scenario.damage_watcher("Watcher", [TrampleAbility.new()])
	trampler.power = 3
	trampler.toughness = 3
	return trampler


## How many times a Watcher's ability triggered.
func _triggers(engine: MmEngine) -> int:
	var count: int = 0
	for event: MmEvent in Scenario.events_of(engine, AbilityTriggeredEvent):
		if (event as AbilityTriggeredEvent).pending.source_name == "Watcher":
			count += 1
	return count
