extends GutTest
## Courser of Kruphix's "You may play lands from the top of your library." (ADR 0054's
## addendum). Courser is a 2/4 costing {0} with Courser of Kruphix's abilities, its landfall
## gaining 1 life. Cub is a 2/2 costing {0}, Spark a sorcery costing {0}, "You gain 1 life.",
## and Wayfinder an enchantment costing {0} with "You may play an additional land on each of
## your turns."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_a_land_on_top_is_offered_as_a_land_play_after_those_in_hand() -> void:
	var engine: MmEngine = _hero_main([Scenario.courser(), _forest(), _cub()], ["Forest"], [Scenario.courser()], [_forest()])
	var hero: MmPlayer = engine.hero()
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	var from_top: int = Scenario.play_land_index(decision, hero.library.top().id)
	var from_hand: int = Scenario.play_land_index(decision, Scenario.card_in_hand(engine, hero, "Forest"))

	assert_ne(from_top, -1)
	assert_ne(from_hand, -1)
	assert_gt(from_top, from_hand, "ADR 0012: the hand's land plays first.")


func test_playing_it_uses_the_land_play_and_the_land_enters_from_the_library() -> void:
	var engine: MmEngine = _hero_main([Scenario.courser(), _forest(), _cub()], ["Forest"], [Scenario.courser()], [_forest()])
	var hero: MmPlayer = engine.hero()
	var size: int = hero.library.size()
	var life: int = hero.life
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_eq(engine.submit(Scenario.play_land_index(decision, hero.library.top().id)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, hero.id, "Forest").size(), 1)
	assert_eq(hero.library.size(), size - 1)
	assert_eq(hero.lands_played_this_turn, 1, "CR 305.2: it is the turn's land play.")
	assert_eq(hero.life, life + 1, "Landfall: a land entered under the Hero's control.")
	var after: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(Scenario.action_index(after, func(action: MmAction) -> bool: return action is PlayLandAction), -1,
		"No land play left, from the hand or the top.")


func test_it_is_not_offered_once_the_land_play_is_used() -> void:
	var engine: MmEngine = _hero_main([Scenario.courser(), _forest(), _cub()], ["Forest"], [Scenario.courser()], [_forest()])
	var hero: MmPlayer = engine.hero()
	var top: int = hero.library.top().id
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_eq(engine.submit(Scenario.play_land_index(decision, Scenario.card_in_hand(engine, hero, "Forest"))), "")

	assert_eq(Scenario.play_land_index(engine.pending_decision() as PriorityDecision, top), -1)


func test_it_is_not_offered_while_a_spell_is_on_the_stack() -> void:
	var engine: MmEngine = _hero_main([Scenario.courser(), _forest(), _spark()], ["Forest"], [Scenario.courser()], [_spark()])
	var hero: MmPlayer = engine.hero()

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Spark")), "")

	assert_eq(Scenario.play_land_index(engine.pending_decision() as PriorityDecision, hero.library.top().id), -1,
		"CR 305.1: a land is played only when the stack is empty.")


func test_a_nonland_card_on_top_is_not_played_or_cast() -> void:
	var engine: MmEngine = _hero_main([Scenario.courser(), _forest(), _cub()], ["Cub"], [Scenario.courser()])
	var top: int = engine.hero().library.top().id
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_eq(Scenario.play_land_index(decision, top), -1)
	assert_false(Scenario.offers_cast(engine, top))


func test_the_villains_courser_lets_only_the_villain_play_from_the_villains_library() -> void:
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([_cub()]),
		Scenario.cycled([Scenario.courser(), _forest(), _forest()]))
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.play_until_step(running, 2, Step.PRECOMBAT_MAIN) != "" or Scenario.cast_and_resolve(running, "Courser") != "":
			return false
		return Scenario.play_until_step(running, 3, Step.PRECOMBAT_MAIN) == "" and Scenario.top_name(running, running.villain()) == "Forest")
	assert_not_null(engine, "No seed gave the needed cards.")

	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_eq(Scenario.play_land_index(decision, engine.villain().library.top().id), -1, "Only its controller's own library.")
	assert_eq(Scenario.play_land_index(decision, engine.hero().library.top().id), -1, "The Hero controls no Courser.")


func test_with_an_additional_land_play_two_lands_are_played_from_the_top_in_a_row() -> void:
	var wayfinder: MmCardDefinition = _wayfinder()
	var engine: MmEngine = _hero_main([Scenario.courser(), _forest(), wayfinder, _forest()], ["Forest", "Forest"],
		[Scenario.courser(), wayfinder])
	var hero: MmPlayer = engine.hero()

	for play: int in 2:
		var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
		assert_eq(engine.submit(Scenario.play_land_index(decision, hero.library.top().id)), "", "Play %d" % play)
		assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, hero.id, "Forest").size(), 2)
	assert_eq(Scenario.play_land_index(engine.pending_decision() as PriorityDecision, hero.library.top().id), -1)


func test_a_land_that_asks_to_be_paid_for_asks_as_it_would_from_the_hand() -> void:
	var shock: MmCardDefinition = Scenario.shock_land("Forest", "Plains")
	var engine: MmEngine = _hero_main([Scenario.courser(), shock, _cub()], [shock.name], [Scenario.courser()])
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_eq(engine.submit(Scenario.play_land_index(decision, engine.hero().library.top().id)), "")

	var asked: ChooseYesOrNoDecision = engine.pending_decision() as ChooseYesOrNoDecision
	assert_not_null(asked, "CR 614.12: asked before it moves.")
	assert_not_null(asked.entry_cost)


func test_playing_from_the_top_is_an_undo_barrier_and_replays() -> void:
	var engine: MmEngine = _hero_main([Scenario.courser(), _forest(), _cub()], ["Forest"], [Scenario.courser()])
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_eq(engine.submit(Scenario.play_land_index(decision, engine.hero().library.top().id)), "")

	assert_false(engine.can_undo(), "ADR 0015: the next card is revealed as this one leaves.")
	assert_eq(MmEngine.replay(_setup, engine.decision_log()).fingerprint(), engine.fingerprint())


func _forest() -> MmCardDefinition:
	return Scenario.basic_land("Forest")


## A 2/2 creature costing {0}.
func _cub() -> MmCardDefinition:
	return Scenario.creature("Cub", 2, 2)


## A sorcery costing {0}: "You gain 1 life."
func _spark() -> MmCardDefinition:
	return Scenario.sorcery("Spark", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])


## An enchantment costing {0}: "You may play an additional land on each of your turns."
func _wayfinder() -> MmCardDefinition:
	var extra: AdditionalLandPlaysAbility = AdditionalLandPlaysAbility.new()
	extra.count = 1
	return Scenario.enchantment("Wayfinder", [extra])


## The Hero's first main phase of Game Turn 3, with [param hero_permanents] cast on Game
## Turn 1, [param hand] in hand, and the top of the Hero's library holding [param tops] in
## order. The Hero's deck cycles through [param deck].
func _hero_main(deck: Array[MmCardDefinition], tops: Array[String], hero_permanents: Variant = null,
		hand: Array[MmCardDefinition] = []) -> MmEngine:
	var permanents: Array[MmCardDefinition] = [deck[0]]
	if hero_permanents != null:
		permanents.assign(hero_permanents)
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled(deck), Scenario.cycled([]))
	_setup = setup
	var engine: MmEngine = Scenario.top_ready(setup, permanents, hand, tops)
	assert_not_null(engine, "No seed gave the needed cards.")
	return engine
