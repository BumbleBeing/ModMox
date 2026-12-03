extends GutTest
## "Discard your hand" as a cost (DiscardHandCost, CR 701.9a, 118, engine ADR 0088's
## sixth addendum), as Reverberating Summons's "{1}{R}, Discard your hand, Sacrifice this
## enchantment: Draw two cards.": every card of the payer's hand goes to their graveyard at
## once, with nothing to choose, paid with the ability's other costs that ask nothing, once
## the mana is paid (CR 601.2h). An empty hand pays it too, as Lion's Eye Diamond's ruling says. Rummage is an
## enchantment costing {0} with that ability at {1}, which the Mana Bird pays; Furnace is an
## artifact costing {0} with "{0}, Discard your hand: You gain 1 life."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_every_card_in_hand_is_discarded_without_a_question() -> void:
	var engine: MmEngine = _hero_main()
	var hand: Array[int] = engine.hero().hand.object_ids()
	assert_gt(hand.size(), 1, "A hand of more than one card.")
	var graveyard: int = engine.hero().graveyard.size()
	var logged: int = engine.event_log().size()

	assert_eq(engine.submit(Scenario.activate_index(engine.pending_decision() as PriorityDecision, _rummage(engine))), "")

	assert_true(engine.pending_decision() is PayManaDecision, "CR 601.2h: nothing to choose, so the mana.")
	assert_eq(Scenario.auto_pay(engine), "")

	assert_eq(Scenario.stack_ids(engine).size(), 1, "Paid, so it is activated.")
	assert_eq(engine.hero().hand.size(), 0, "The whole hand.")
	assert_eq(engine.hero().graveyard.size(), graveyard + hand.size() + 1, "And the Rummage sacrificed.")
	assert_eq(_discards_since(engine, logged).size(), hand.size())
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.hero().hand.size(), 2, "Draw two cards.")


func test_the_hand_is_discarded_all_at_once() -> void:
	var engine: MmEngine = _hero_main()
	var hand: int = engine.hero().hand.size()
	var logged: int = engine.event_log().size()

	assert_eq(Scenario.activate(engine, _furnace(engine)), "")

	var batches: Dictionary[int, bool] = {}
	for discarded: MmEvent in _discards_since(engine, logged):
		batches[discarded.batch] = true
	assert_eq(_discards_since(engine, logged).size(), hand)
	assert_eq(batches.size(), 1, "ADR 0017: one batch of %d cards." % hand)


func test_an_empty_hand_pays_it() -> void:
	var engine: MmEngine = _hero_main()
	var life: int = engine.hero().life
	assert_eq(Scenario.activate(engine, _furnace(engine)), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.hero().hand.size(), 0)

	assert_ne(Scenario.activate_index(engine.pending_decision() as PriorityDecision, _furnace(engine)), -1,
		"Offered with an empty hand.")
	assert_eq(Scenario.activate(engine, _furnace(engine)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().life, life + 2)


func test_a_replay_discards_the_same_hand() -> void:
	var setup: MmEncounterSetup = _setup()
	var engine: MmEngine = _hero_main_from(setup)
	assert_eq(Scenario.activate(engine, _rummage(engine)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var replayed: MmEngine = MmEngine.replay(setup, engine.decision_log())

	assert_eq(replayed.fingerprint(), engine.fingerprint())


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_discard_hand_cost.tres"
	assert_eq(ResourceSaver.save(Scenario.rummage(), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var costs: Array[MmCost] = (loaded.abilities[0] as ActivatedAbility).costs
	assert_true(costs[0] is DiscardHandCost)
	assert_true(costs[1] is SacrificeThisCost)
	DirAccess.remove_absolute(path)


# --- Helpers ---------------------------------------------------------------------------


## The discards logged after the first [param from] events.
func _discards_since(engine: MmEngine, from: int) -> Array[MmEvent]:
	return engine.event_log().slice(from).filter(func(event: MmEvent) -> bool:
		return event is ZoneChangeEvent and (event as ZoneChangeEvent).reason == ZoneChangeEvent.Reason.DISCARD)


func _rummage(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, "Rummage")


func _furnace(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, "Furnace")


func _permanents() -> Array[MmCardDefinition]:
	var furnace: ActivatedAbility = Scenario.activated(Scenario.mana_cost(0), [Scenario.discard_hand_cost()],
		[Scenario.gain_life(1, Scenario.you())])
	return [Scenario.rummage(), Scenario.artifact("Furnace", [furnace]), Scenario.mana_bird()]


func _setup() -> MmEncounterSetup:
	return Scenario.combat_setup(_permanents(), [] as Array[MmCardDefinition], [] as Array[MmCardDefinition])


## The Hero in their main phase of Game Turn 3 with the Rummage, the Furnace and the Bird
## cast on Game Turn 1.
func _hero_main() -> MmEngine:
	return _hero_main_from(_setup())


func _hero_main_from(setup: MmEncounterSetup) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(setup, _permanents(), no_cards, no_cards, no_cards,
		3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
