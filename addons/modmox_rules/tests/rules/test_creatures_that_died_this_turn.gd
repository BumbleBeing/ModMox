extends GutTest
## "For each creature that died under your control this turn", as Callous Sell-Sword says
## (CR 700.4, engine ADR 0095's fifth addendum): a DiedThisTurnValue counts the creatures put
## into a graveyard from the battlefield this turn under that player's control, each as it
## last existed, a token too. Sell-Sword is a 2/2 costing {0}: "This creature enters with a
## +1/+1 counter on it for each creature that died under your control this turn." Doom is an
## instant costing {0}: "Destroy target creature."; Kittens one making a 1/1 Cat.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const PLUS := MmCounter.Kind.PLUS_ONE_PLUS_ONE


func test_two_of_your_creatures_died_so_it_enters_with_two_counters() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Squire", 1, 1), Scenario.creature("Page", 1, 1)],
		[_sell_sword(), Scenario.free_destroy("Doom"), Scenario.free_destroy("Ruin")])
	assert_eq(Scenario.cast_and_resolve(engine, "Doom",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Squire"))]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Ruin",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Page"))]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Sell-Sword"), "")

	assert_eq(Scenario.counters_on(engine, Scenario.permanent_named(engine, engine.hero().id, "Sell-Sword"), PLUS), 2)


func test_an_opponents_creature_that_died_does_not_count() -> void:
	var engine: MmEngine = _hero_main([], [_sell_sword(), Scenario.free_destroy("Doom")], [Scenario.creature("Ogre", 3, 3)])
	assert_eq(Scenario.cast_and_resolve(engine, "Doom",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Ogre"))]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Sell-Sword"), "")

	assert_eq(Scenario.counters_on(engine, Scenario.permanent_named(engine, engine.hero().id, "Sell-Sword"), PLUS), 0)


func test_a_token_that_died_counts() -> void:
	var engine: MmEngine = _hero_main([], [_sell_sword(), Scenario.free_tokens("Kittens", Scenario.cat()),
		Scenario.free_destroy("Doom")])
	assert_eq(Scenario.cast_and_resolve(engine, "Kittens"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(Scenario.tokens_on_battlefield(engine)[0])]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Sell-Sword"), "")

	assert_eq(Scenario.counters_on(engine, Scenario.permanent_named(engine, engine.hero().id, "Sell-Sword"), PLUS), 1)


func test_a_creature_returned_to_hand_did_not_die_and_a_new_turn_forgets() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Squire", 1, 1), Scenario.creature("Page", 1, 1)],
		[Scenario.free_bounce("Bounce"), Scenario.free_destroy("Doom")])
	var died: DiedThisTurnValue = DiedThisTurnValue.new()
	var hero: MmEffectContext = MmEffectContext.new(engine.hero().id, 0)
	assert_eq(Scenario.cast_and_resolve(engine, "Bounce",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Squire"))]), "")
	assert_eq(died.evaluate(engine.game_state(), hero), 0, "Returned to hand, it never died.")
	assert_eq(Scenario.cast_and_resolve(engine, "Doom",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Page"))]), "")
	assert_eq(died.evaluate(engine.game_state(), hero), 1)

	assert_eq(Scenario.play_until_game_turn(engine, engine.game_state().game_turn + 1), "")

	assert_eq(died.evaluate(engine.game_state(), hero), 0)


func _sell_sword() -> MmCardDefinition:
	return Scenario.creature("Sell-Sword", 2, 2, [Scenario.enters_with_counters(DiedThisTurnValue.new())])


## The Hero's first main phase on Game Turn 3 with [param hero_permanents] and
## [param villain_permanents] out, holding [param hand].
func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition],
		villain_permanents: Array[MmCardDefinition] = []) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
