extends GutTest
## Reinforce (CR 702.77a, engine ADR 0114): "Reinforce N—[cost]" means "[Cost], Discard this
## card: Put N +1/+1 counters on target creature.", an activated ability that works only
## while its card is in its owner's hand, with no timing restriction, as cycling's does
## (ADR 0059). Discarding the card is a cost. Reinforcer is a sorcery costing {0}, "You gain
## 1 life", with reinforce 3—{0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const PLUS: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE


func test_reinforce_discards_the_card_and_puts_its_counters_on_the_target() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bears", 2, 2)], [Scenario.reinforcer()])
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Bears")
	var life: int = engine.hero().life

	assert_eq(Scenario.activate(engine, Scenario.card_in_hand(engine, engine.hero(), "Reinforcer"), [MmReference.to_object(bears)]), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Reinforcer"), -1, "Discarding it is part of the cost.")
	assert_eq(Scenario.last_reason_into(engine, MmZone.Kind.GRAVEYARD), ZoneChangeEvent.Reason.DISCARD)
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.counters_on(engine, bears, PLUS), 3)
	assert_eq(Scenario.pt(engine, bears), [5, 5])
	assert_eq(engine.hero().life, life, "The card's spell never happened.")


func test_a_creature_card_with_reinforce_cannot_reinforce_from_the_battlefield_or_a_graveyard() -> void:
	var cub: MmCardDefinition = Scenario.creature("Cub", 1, 1, [Scenario.reinforce(1, Scenario.mana_cost(0))])
	var engine: MmEngine = _hero_main([cub], [Scenario.reinforcer()])
	var on_battlefield: int = Scenario.permanent_named(engine, engine.hero().id, "Cub")
	assert_eq(Scenario.activate_index(engine.pending_decision() as PriorityDecision, on_battlefield), -1,
		"CR 702.77a: only while it is in its owner's hand.")

	assert_eq(Scenario.activate(engine, Scenario.card_in_hand(engine, engine.hero(), "Reinforcer"),
		[MmReference.to_object(on_battlefield)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var in_graveyard: int = Scenario.card_in_graveyard(engine, engine.hero(), "Reinforcer")
	assert_eq(Scenario.activate_index(engine.pending_decision() as PriorityDecision, in_graveyard), -1)


func test_with_its_target_gone_the_card_is_still_discarded() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bears", 2, 2)], [Scenario.reinforcer(), Scenario.free_destroy("Kill")])
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Bears")
	var reinforcer: int = Scenario.card_in_hand(engine, engine.hero(), "Reinforcer")
	assert_eq(Scenario.activate(engine, reinforcer, [MmReference.to_object(bears)]), "")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Kill"), [MmReference.to_object(bears)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Reinforcer"), -1)
	assert_null(engine.game_state().object(reinforcer), "Discarded as it was activated (ADR 0008), whatever became of its target.")


func test_it_may_reinforce_in_the_other_players_turn() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bears", 2, 2)], [Scenario.reinforcer()])
	assert_eq(Scenario.play_until_step(engine, 4, Step.END), "")
	assert_eq(Scenario.pass_priority(engine), "", "The Villain has priority first in their own turn.")
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Bears")

	assert_eq(Scenario.activate(engine, Scenario.card_in_hand(engine, engine.hero(), "Reinforcer"), [MmReference.to_object(bears)]),
		"", "CR 702.77a: reinforce has no timing restriction.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.counters_on(engine, bears, PLUS), 3)


func _hero_main(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, no_cards, hero_extras)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, no_cards, hero_extras, no_cards,
		3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
