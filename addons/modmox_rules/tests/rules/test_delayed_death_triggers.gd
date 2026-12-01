extends GutTest
## A delayed triggered ability that waits for a creature to die this turn (CR 603.7), as
## Otherworldly Outburst makes one: "Target creature gets +1/+0 until end of turn. When that
## creature dies this turn, create a 3/2 colorless Eldrazi Horror creature token." It is bound
## to the creature its spell found as it resolved, triggers only on that creature's dying,
## once, under the control of the spell's controller, and is gone as the turn ends (engine ADR
## 0103's addendum). Outburst is an instant costing {0} that does that; Zap one that deals 2
## damage to any target and Banish one that exiles target creature.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const NO_CARDS: Array[MmCardDefinition] = []

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_when_that_creature_dies_this_turn_the_token_is_created() -> void:
	var engine: MmEngine = _hero_main()
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.cast_and_resolve(engine, "Outburst", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.pt(engine, bear), [3, 2])

	assert_eq(Scenario.cast_and_resolve(engine, "Zap", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_horrors(engine, engine.hero().id), 1)
	assert_eq(engine.game_state().delayed_triggers.size(), 0, "CR 603.7c: it triggers once, and is gone.")


func test_another_creature_dying_does_not_trigger_it() -> void:
	var engine: MmEngine = _hero_main()
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var lion: int = Scenario.permanent_named(engine, engine.villain().id, "Lion")
	assert_eq(Scenario.cast_and_resolve(engine, "Outburst", [MmReference.to_object(bear)]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Zap", [MmReference.to_object(lion)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_horrors(engine, engine.hero().id), 0)
	assert_eq(engine.game_state().delayed_triggers.size(), 1, "Still waiting for the Bear.")


func test_it_is_gone_once_the_turn_ends() -> void:
	var engine: MmEngine = _hero_main()
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.cast_and_resolve(engine, "Outburst", [MmReference.to_object(bear)]), "")

	Scenario.play_until_game_turn(engine, 4)

	assert_eq(engine.game_state().delayed_triggers.size(), 0, "CR 514.2: \"this turn\" ends at cleanup.")
	assert_eq(Scenario.pt(engine, bear), [2, 2])


func test_a_creature_exiled_does_not_die_so_nothing_triggers() -> void:
	var engine: MmEngine = _hero_main()
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.cast_and_resolve(engine, "Outburst", [MmReference.to_object(bear)]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Banish", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_horrors(engine, engine.hero().id), 0, "CR 700.4: dying is going to a graveyard.")


func test_the_token_is_the_spells_controllers_when_the_creature_was_the_opponents() -> void:
	var engine: MmEngine = _hero_main()
	var lion: int = Scenario.permanent_named(engine, engine.villain().id, "Lion")
	assert_eq(Scenario.cast_and_resolve(engine, "Outburst", [MmReference.to_object(lion)]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Zap", [MmReference.to_object(lion)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_horrors(engine, engine.hero().id), 1, "CR 603.7d: its controller is the spell's.")
	assert_eq(_horrors(engine, engine.villain().id), 0)


func test_simulation_copies_and_replays_keep_what_it_waits_for() -> void:
	var engine: MmEngine = _hero_main()
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.cast_and_resolve(engine, "Outburst", [MmReference.to_object(bear)]), "")

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())

	assert_eq(replayed.fingerprint(), engine.fingerprint())
	assert_eq(Scenario.cast_and_resolve(copy, "Zap", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(copy), "")
	assert_eq(_horrors(copy, copy.hero().id), 1)


func _horrors(engine: MmEngine, player_id: int) -> int:
	return Scenario.permanents_named(engine, player_id, "Eldrazi Horror Token").size()


## An instant costing {0}: "Target creature gets +1/+0 until end of turn. When that creature
## dies this turn, create a 3/2 colorless Eldrazi Horror creature token."
func _outburst() -> MmCardDefinition:
	var horror: MmCardDefinition = Scenario.token(3, 2, [], ["Eldrazi", "Horror"])
	return Scenario.instant("Outburst", Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))],
		[Scenario.until_end_of_turn(Scenario.modify_pt(1, 0, Scenario.targeted(0))),
			Scenario.when_dies_this_turn(Scenario.targeted(0), [Scenario.create_tokens(horror)])])


## The Hero in their main phase of Game Turn 3 with a 2/2 Bear against the Villain's 2/1 Lion,
## holding an Outburst, a Zap and a Banish.
func _hero_main() -> MmEngine:
	var hero: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2)]
	var villain: Array[MmCardDefinition] = [Scenario.creature("Lion", 2, 1)]
	var hand: Array[MmCardDefinition] = [_outburst(), Scenario.free_shock("Zap", 2), Scenario.exile_spell("Banish")]
	var setup: MmEncounterSetup = Scenario.combat_setup(hero, villain, hand)
	_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero, villain, hand, NO_CARDS, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
