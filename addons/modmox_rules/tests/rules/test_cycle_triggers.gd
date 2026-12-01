extends GutTest
## "When you cycle this card" (CR 702.29c): "When you discard this card to pay a cycling
## cost", as Deem Worthy's "When you cycle this card, you may have it deal 2 damage to target
## creature." It triggers from the graveyard the card is then in (engine ADR 0094's addendum),
## as the cycling cost is paid, so it resolves before the card is drawn, and the card there is
## the source of what it does (CycledTrigger, engine ADR 0059's addendum). Worthy is an instant
## costing {0}, "You gain 1 life", with cycling {0} and that ability; Cycler the same without
## it. The Villain has a 2/1 Lion.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const NO_CARDS: Array[MmCardDefinition] = []


func test_cycling_it_triggers_and_on_yes_it_deals_two_damage() -> void:
	var engine: MmEngine = _hero_main([_worthy()])
	var lion: int = Scenario.permanent_named(engine, engine.villain().id, "Lion")
	var hand: int = engine.hero().hand.size()

	assert_eq(Scenario.activate(engine, Scenario.card_in_hand(engine, engine.hero(), "Worthy")), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(lion)), "")
	assert_eq(Scenario.stack_ids(engine).size(), 2, "The trigger above the cycling ability.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Lion").size(), 0)
	assert_eq(engine.hero().hand.size(), hand, "One card cycled, one drawn.")
	assert_eq(engine.hero().life, 20, "The card's spell never happened.")


func test_on_no_it_deals_no_damage() -> void:
	var engine: MmEngine = _hero_main([_worthy()])
	var lion: int = Scenario.permanent_named(engine, engine.villain().id, "Lion")
	assert_eq(Scenario.activate(engine, Scenario.card_in_hand(engine, engine.hero(), "Worthy")), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(lion)), "")

	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Lion"), lion)


func test_cycling_another_card_does_not_trigger_it() -> void:
	var engine: MmEngine = _hero_main([_worthy(), Scenario.cycler("Cycler", Scenario.mana_cost(0))])
	var lion: int = Scenario.permanent_named(engine, engine.villain().id, "Lion")
	assert_eq(Scenario.activate(engine, Scenario.card_in_hand(engine, engine.hero(), "Worthy")), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(lion)), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.activate(engine, Scenario.card_in_hand(engine, engine.hero(), "Cycler")), "")

	assert_eq(Scenario.stack_ids(engine).size(), 1, "Only the Cycler's cycling ability: Worthy in the graveyard sees nothing.")


func test_discarding_it_another_way_does_not_trigger_it() -> void:
	var rummage: MmCardDefinition = Scenario.instant("Rummage", Scenario.mana_cost(0), [], [Scenario.discard()])
	var engine: MmEngine = _hero_main([_worthy(), rummage])
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Rummage")), "")
	Scenario.autoplay(engine, func(running: MmEngine) -> bool: return running.pending_decision() is ChooseCardsToDiscardDecision)
	var discarding: ChooseCardsToDiscardDecision = engine.pending_decision() as ChooseCardsToDiscardDecision
	assert_not_null(discarding)

	assert_eq(engine.submit([Scenario.card_in_hand(engine, engine.hero(), "Worthy")]), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Worthy"), -1)
	assert_eq(Scenario.stack_ids(engine).size(), 0, "Discarded, not cycled.")


## An instant costing {0}: "You gain 1 life." Cycling {0}. "When you cycle this card, you may
## have it deal 2 damage to target creature."
func _worthy() -> MmCardDefinition:
	var definition: MmCardDefinition = Scenario.cycler("Worthy", Scenario.mana_cost(0))
	definition.abilities.append(Scenario.when_you_cycle([Scenario.may(Scenario.deal_damage(2, Scenario.targeted(0)))],
		[Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))]))
	return definition


## The Hero in their main phase of Game Turn 3 holding [param hand], against a 2/1 Lion.
func _hero_main(hand: Array[MmCardDefinition]) -> MmEngine:
	var villain: Array[MmCardDefinition] = [Scenario.creature("Lion", 2, 1)]
	var setup: MmEncounterSetup = Scenario.combat_setup(NO_CARDS, villain, hand)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, NO_CARDS, villain, hand, NO_CARDS, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
