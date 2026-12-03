extends GutTest
## "Whenever [filter] becomes blocked" (CR 509.3c, engine ADR 0017's third addendum): a
## BlockersDeclaredTrigger with is_becomes_blocked, whose Filter matches attackers, triggers
## once for each attacker that matches and is blocked, however many creatures block it, with
## that attacker as "that creature". The Hero's Spiker is a 2/2 Bear costing {0}, after
## Tormentor's Helm: "Whenever this creature becomes blocked, it deals 1 damage to defending
## player."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_blocked_by_two_it_triggers_once_and_the_attacker_deals_the_damage() -> void:
	var engine: MmEngine = _blockers_ready([_spiker()], Scenario.copies(_wolf(), 2))
	var bear: int = _bears(engine)[0]
	var wolves: Array[int] = Scenario.permanents_named(engine, engine.villain().id, "Wolf")
	var life: int = engine.villain().life

	assert_eq(Scenario.declare_blockers(engine, [[wolves[0], bear], [wolves[1], bear]]), "")

	assert_eq(_that_creatures(engine), [bear], "CR 509.3c: once, however many block it.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.villain().life, life - 1, "Defending player.")
	var dealt: Array[MmEvent] = Scenario.events_of(engine, DamageEvent).filter(func(event: MmEvent) -> bool:
		return not (event as DamageEvent).is_combat)
	assert_eq(dealt.size(), 1)
	assert_eq((dealt[0] as DamageEvent).source_object_id, bear, "\"It deals\": the creature, not the ability's source.")


func test_unblocked_it_triggers_nothing() -> void:
	var engine: MmEngine = _blockers_ready([_spiker()], [_wolf()])

	assert_eq(Scenario.declare_blockers(engine, []), "")

	assert_eq(_that_creatures(engine), [])


func test_a_blocker_triggers_nothing_of_its_own() -> void:
	# The Wolf blocks; it never becomes blocked, so the Villain's Spiker-like Wolf is quiet.
	var engine: MmEngine = _blockers_ready([_bear()], [_spiker("Wolf")])
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")

	assert_eq(Scenario.declare_blockers(engine, [[wolf, _bears(engine)[0]]]), "")

	assert_eq(_that_creatures(engine, "Wolf"), [])


func test_two_attackers_blocked_trigger_a_watcher_once_for_each() -> void:
	var engine: MmEngine = _blockers_ready([_watcher(), _bear(), _bear()], Scenario.copies(_wolf(), 2))
	var bears: Array[int] = _bears(engine)
	var wolves: Array[int] = Scenario.permanents_named(engine, engine.villain().id, "Wolf")
	var life: int = engine.hero().life

	assert_eq(Scenario.declare_blockers(engine, [[wolves[0], bears[1]], [wolves[1], bears[0]]]), "")

	assert_eq(_that_creatures(engine, "Watcher"), [bears[0], bears[1]], "Once for each attacker, in ID order.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.hero().life, life + 2)


func test_a_watcher_ignores_an_opponents_blocked_attackers() -> void:
	var engine: MmEngine = _blockers_ready([_bear()], [_watcher(), _wolf()])
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")

	assert_eq(Scenario.declare_blockers(engine, [[wolf, _bears(engine)[0]]]), "")

	assert_eq(_that_creatures(engine, "Watcher"), [], "\"A creature you control\": the Villain's Watcher, the Hero's Bear.")


# --- Helpers ---------------------------------------------------------------------------


## A 2/2 Bear costing {0}: "Whenever this creature becomes blocked, it deals 1 damage to
## defending player."
func _spiker(card_name: String = "Bear") -> MmCardDefinition:
	var damage: DealDamageEffect = Scenario.deal_damage(1, DefendingPlayerSelection.new())
	damage.source = TriggeringObjectSelection.new()
	var effects: Array[MmEffect] = [damage]
	return Scenario.creature(card_name, 2, 2, [Scenario.triggered(_becomes_blocked(IsSourceFilter.new()), effects)])


## An artifact costing {0}: "Whenever a creature you control becomes blocked, you gain 1
## life."
func _watcher() -> MmCardDefinition:
	var gain: Array[MmEffect] = [Scenario.gain_life(1, Scenario.you())]
	return Scenario.artifact("Watcher", [Scenario.triggered(_becomes_blocked(Scenario.creature_you_control()), gain)])


func _becomes_blocked(filter: MmFilter) -> BlockersDeclaredTrigger:
	var trigger: BlockersDeclaredTrigger = BlockersDeclaredTrigger.new()
	trigger.filter = filter
	trigger.is_becomes_blocked = true
	return trigger


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2)


func _wolf() -> MmCardDefinition:
	return Scenario.creature("Wolf", 1, 1)


## [param hero_permanents] and [param villain_permanents] on the battlefield, every Bear of
## the Hero's attacking, and the Villain's blockers decision pending.
func _blockers_ready(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.combat_ready(hero_permanents, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	assert_eq(Scenario.declare_attackers(engine, _bears(engine)), "")
	assert_eq(Scenario.pass_to_blockers(engine), "")
	return engine


func _bears(engine: MmEngine) -> Array[int]:
	return Scenario.permanents_named(engine, engine.hero().id, "Bear")


## "That creature" of each trigger of [param source_name]'s abilities, in the order they
## triggered.
func _that_creatures(engine: MmEngine, source_name: String = "Bear") -> Array[int]:
	var found: Array[int] = []
	for event: MmEvent in Scenario.events_of(engine, AbilityTriggeredEvent):
		var pending: PendingTrigger = (event as AbilityTriggeredEvent).pending
		if pending.source_name == source_name:
			found.append(pending.triggering_object_id)
	return found
