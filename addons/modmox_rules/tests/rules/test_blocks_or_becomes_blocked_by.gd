extends GutTest
## "Whenever [filter] blocks or becomes blocked by a creature" (CR 509.3b, 509.3d, engine ADR
## 0017's fourth addendum): a BlockersDeclaredTrigger with is_or_becomes_blocked_by triggers
## once for each block a creature that matches is in, as the blocker or as the attacker, with
## "that creature" the other creature of that block. The Sluggard is a 2/2 costing {0} with
## the Sluggish Hex's ability: "Whenever this creature blocks or becomes blocked by a
## creature, that creature gains first strike until end of turn."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_blocking_an_attacker_triggers_it_once_with_that_attacker_as_that_creature() -> void:
	var engine: MmEngine = _blockers_ready([_bear()], [_sluggard()], "Bear")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var sluggard: int = Scenario.permanent_named(engine, engine.villain().id, "Sluggard")

	assert_eq(Scenario.declare_blockers(engine, [[sluggard, bear]]), "")

	assert_eq(_that_creatures(engine), [bear], "CR 509.3b: the attacker it blocks.")


func test_blocked_by_two_it_triggers_once_for_each_blocker() -> void:
	var engine: MmEngine = _blockers_ready([_sluggard()], Scenario.copies(_wolf(), 2), "Sluggard")
	var sluggard: int = Scenario.permanent_named(engine, engine.hero().id, "Sluggard")
	var wolves: Array[int] = Scenario.permanents_named(engine, engine.villain().id, "Wolf")

	assert_eq(Scenario.declare_blockers(engine, [[wolves[1], sluggard], [wolves[0], sluggard]]), "")

	assert_eq(_that_creatures(engine), [wolves[0], wolves[1]], "CR 509.3d: once for each blocker, in ID order.")


func test_a_block_it_is_not_in_triggers_nothing() -> void:
	var engine: MmEngine = _blockers_ready([_sluggard(), _bear()], [_wolf()], "")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")

	assert_eq(Scenario.declare_blockers(engine, [[wolf, bear]]), "")

	assert_eq(_that_creatures(engine), [])


func test_unblocked_it_triggers_nothing() -> void:
	var engine: MmEngine = _blockers_ready([_sluggard()], [_wolf()], "Sluggard")

	assert_eq(Scenario.declare_blockers(engine, []), "")

	assert_eq(_that_creatures(engine), [])


func test_its_blocker_gains_first_strike_and_kills_it_before_it_deals_damage() -> void:
	var engine: MmEngine = _blockers_ready([_sluggard()], [_wolf(2)], "Sluggard")
	var sluggard: int = Scenario.permanent_named(engine, engine.hero().id, "Sluggard")
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")

	assert_eq(Scenario.declare_blockers(engine, [[wolf, sluggard]]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.pass_until_step(engine, Step.POSTCOMBAT_MAIN), "")

	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Sluggard"), [] as Array[int],
		"CR 510.4: the Wolf's first-strike damage killed it.")
	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Wolf"), [wolf], "It never dealt its damage.")


# --- Helpers ---------------------------------------------------------------------------


## A 2/2 costing {0}: "Whenever this creature blocks or becomes blocked by a creature, that
## creature gains first strike until end of turn."
func _sluggard() -> MmCardDefinition:
	var first_strike: Array[MmAbility] = [FirstStrikeAbility.new()]
	var gains: Array[MmEffect] = [Scenario.until_end_of_turn(
		Scenario.gain_abilities(first_strike, TriggeringObjectSelection.new()))]
	return Scenario.creature("Sluggard", 2, 2, [Scenario.triggered(Scenario.blocks_or_becomes_blocked_by(), gains)])


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2)


func _wolf(power: int = 1) -> MmCardDefinition:
	return Scenario.creature("Wolf", power, power)


## [param hero_permanents] and [param villain_permanents] on the battlefield, every creature
## of the Hero's named [param attacker_name] attacking, or every creature of theirs with an
## empty name, and the Villain's blockers decision pending.
func _blockers_ready(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		attacker_name: String) -> MmEngine:
	var engine: MmEngine = Scenario.combat_ready(hero_permanents, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	var names: Array[String] = []
	for definition: MmCardDefinition in hero_permanents:
		if (attacker_name == "" or definition.name == attacker_name) and not names.has(definition.name):
			names.append(definition.name)
	var attackers: Array[int] = []
	for card_name: String in names:
		attackers.append_array(Scenario.permanents_named(engine, engine.hero().id, card_name))
	attackers.sort()
	assert_eq(Scenario.declare_attackers(engine, attackers), "")
	assert_eq(Scenario.pass_to_blockers(engine), "")
	return engine


## "That creature" of each trigger of the Sluggard's ability, in the order they triggered.
func _that_creatures(engine: MmEngine) -> Array[int]:
	var found: Array[int] = []
	for event: MmEvent in Scenario.events_of(engine, AbilityTriggeredEvent):
		var pending: PendingTrigger = (event as AbilityTriggeredEvent).pending
		if pending.source_name == "Sluggard":
			found.append(pending.triggering_object_id)
	return found
