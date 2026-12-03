extends GutTest
## "Multicolored" (CR 105.2b): an object of two or more colors, as Mage Tower Referee's
## "Whenever you cast a multicolored spell, put a +1/+1 counter on this creature." Referee is
## a 2/1 costing {0} with that ability; each Word is an instant costing {0} whose colors are
## its color indicator's.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CardColor := MmCardTypes.CardColor
const PLUS_ONE := MmCounter.Kind.PLUS_ONE_PLUS_ONE


func test_casting_a_spell_of_two_colors_puts_a_counter_on_it() -> void:
	var engine: MmEngine = _hero_main([_word("Azorius Word", [CardColor.WHITE, CardColor.BLUE])])
	var referee: int = Scenario.permanent_named(engine, engine.hero().id, "Referee")

	assert_eq(Scenario.cast_and_resolve(engine, "Azorius Word"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, referee, PLUS_ONE), 1)


func test_casting_a_spell_of_one_color_or_none_puts_no_counter_on_it() -> void:
	var red: Array[CardColor] = [CardColor.RED]
	var colorless: Array[CardColor] = []
	var engine: MmEngine = _hero_main([_word("Red Word", red), _word("Gray Word", colorless)])
	var referee: int = Scenario.permanent_named(engine, engine.hero().id, "Referee")

	assert_eq(Scenario.cast_and_resolve(engine, "Red Word"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Gray Word"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, referee, PLUS_ONE), 0)
	assert_eq(Scenario.triggers_of(engine, "Referee"), 0)


func test_it_matches_a_permanent_of_three_colors_and_never_a_player() -> void:
	var engine: MmEngine = _hero_main([])
	var state: MmGameState = engine.game_state()
	var referee: int = Scenario.permanent_named(engine, engine.hero().id, "Referee")
	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, referee)
	var filter: MulticoloredFilter = MulticoloredFilter.new()

	assert_false(filter.matches(state, MmReference.to_object(referee), context), "The Referee is colorless.")
	assert_false(filter.matches(state, MmReference.to_player(engine.hero().id), context))
	var shard: int = Scenario.permanent_named(engine, engine.hero().id, "Shard")
	assert_true(filter.matches(state, MmReference.to_object(shard), context))


## A 2/1 costing {0}: "Whenever you cast a multicolored spell, put a +1/+1 counter on this
## creature."
func _referee() -> MmCardDefinition:
	var counter: Array[MmEffect] = [Scenario.put_counters(PLUS_ONE, 1, SourceSelection.new())]
	return Scenario.creature("Referee", 2, 1, [Scenario.triggered(Scenario.casts(MulticoloredFilter.new(), MmTrigger.Whose.YOU), counter)])


## An instant costing {0} of [param colors]: "You gain 1 life."
func _word(card_name: String, colors: Array[CardColor]) -> MmCardDefinition:
	var word: MmCardDefinition = Scenario.instant(card_name, Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
	word.color_indicator = colors
	return word


func _hero_main(hand: Array[MmCardDefinition]) -> MmEngine:
	var shard: MmCardDefinition = Scenario.creature("Shard", 1, 1)
	shard.color_indicator = [CardColor.WHITE, CardColor.BLUE, CardColor.BLACK]
	var engine: MmEngine = Scenario.hero_main([shard, _referee()], hand)  # The Shard before the Referee sees it cast.
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
