extends GutTest
## The Agent and stun counters (CR 122.1d, ADR 0107), after Galvanic Giant's "Whenever you
## cast a spell with mana value 5 or greater, tap target creature an opponent controls and
## put a stun counter on it.": putting a stun counter is aimed as a tap is, at the other
## player's creature worth most, which is kept tapped through their next untap step.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_the_trigger_taps_and_stuns_the_opposing_creature_worth_most() -> void:
	for agent: AiAgent in [AiAgent.new(null, AiAgent.Mode.CHEAP), AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy()),
			AiAgent.new()]:
		var engine: MmEngine = AiScenario.ready_with([_giant()],
			[Scenario.creature("Ogre", 4, 4), Scenario.creature("Squire", 1, 1)], [_gift()])
		assert_not_null(engine, "No seed gave the needed hand.")
		var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")
		assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Gift")), "")
		assert_eq(AiScenario.pass_to(engine, engine.hero().id, ChooseTargetDecision), "")

		var aimed: int = AiScenario.ask(engine, agent)

		assert_eq(AiScenario.chosen_target(engine, aimed).id, ogre)
		assert_eq(engine.submit(aimed), "")
		assert_eq(Scenario.resolve_stack(engine), "")
		assert_true(engine.game_state().object(ogre).is_tapped)
		assert_eq(engine.game_state().object(ogre).counters_of(MmCounter.Kind.STUN), 1)


func test_a_stun_counter_is_aimed_as_a_tap_is() -> void:
	var effects: Array[MmEffect] = [Scenario.put_counters(MmCounter.Kind.STUN, 1, Scenario.targeted(0))]

	assert_true(AiTiming.is_harmful(effects), "It is aimed at the other player's creatures.")
	assert_true(AiTiming.taps(effects), "Scored once the turn is over, as a tap is.")


## A 3/3 costing {0} with Galvanic Giant's trigger, for any instant rather than a spell with
## mana value 5 or greater, since a free spell has mana value 0.
func _giant() -> MmCardDefinition:
	var cast: SpellCastTrigger = SpellCastTrigger.new()
	cast.whose = MmTrigger.Whose.YOU
	cast.filter = Scenario.of_type(MmCardTypes.CardType.INSTANT)
	var stuns: TriggeredAbility = Scenario.triggered(cast,
		[Scenario.tap(Scenario.targeted(0)), Scenario.put_counters(MmCounter.Kind.STUN, 1, Scenario.targeted(0))],
		[Scenario.target(Scenario.creature_you_dont_control())])
	return Scenario.creature("Giant", 3, 3, [stuns])


## An instant costing {0}: "You gain 1 life."
func _gift() -> MmCardDefinition:
	return Scenario.instant("Gift", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
