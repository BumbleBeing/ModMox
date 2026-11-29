extends GutTest
## Stun counters (CR 122.1d): "If a permanent with a stun counter on it would become untapped,
## instead remove a stun counter from it." The game rules generate the replacement (ADR 0107),
## so it applies to every untap, an untap step's and an effect's alike, and only to a
## permanent that would become untapped: one that is untapped, or that its controller's untap
## step leaves tapped, keeps its counters. The Villain's Ogre is cast in Game Turn 2, so the
## Villain's untap steps are in even Game Turns and the Hero's in odd ones.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const STUN := MmCounter.Kind.STUN

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_a_stunned_creature_stays_tapped_through_its_controllers_untap_step_and_loses_the_counter() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_impede()])

	assert_eq(Scenario.cast_and_resolve(engine, "Impede", [MmReference.to_object(_ogre(engine))]), "")

	var ogre: MmGameObject = engine.game_state().object(_ogre(engine))
	assert_true(ogre.is_tapped)
	assert_eq(ogre.counters_of(STUN), 1)
	assert_eq(Scenario.play_until_step(engine, 4, Step.PRECOMBAT_MAIN), "")
	assert_true(ogre.is_tapped, "CR 122.1d: a stun counter is removed instead.")
	assert_eq(ogre.counters_of(STUN), 0)
	assert_eq(Scenario.play_until_step(engine, 6, Step.PRECOMBAT_MAIN), "")
	assert_false(ogre.is_tapped)


func test_three_stun_counters_keep_it_tapped_through_three_untap_steps() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_impede("Impede", 3)])
	assert_eq(Scenario.cast_and_resolve(engine, "Impede", [MmReference.to_object(_ogre(engine))]), "")
	var ogre: MmGameObject = engine.game_state().object(_ogre(engine))

	for game_turn: int in [4, 6, 8]:
		assert_eq(Scenario.play_until_step(engine, game_turn, Step.PRECOMBAT_MAIN), "")
		assert_true(ogre.is_tapped, "Still stunned in Game Turn %d." % game_turn)
	assert_eq(Scenario.play_until_step(engine, 10, Step.PRECOMBAT_MAIN), "")

	assert_false(ogre.is_tapped)
	assert_eq(ogre.counters_of(STUN), 0)


func test_an_untap_effect_removes_a_stun_counter_instead() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_impede("Impede", 2), Scenario.free_untap("Wake")])
	assert_eq(Scenario.cast_and_resolve(engine, "Impede", [MmReference.to_object(_ogre(engine))]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Wake", [MmReference.to_object(_ogre(engine))]), "")

	var ogre: MmGameObject = engine.game_state().object(_ogre(engine))
	assert_true(ogre.is_tapped)
	assert_eq(ogre.counters_of(STUN), 1)
	assert_eq(Scenario.events_of(engine, UntapEvent).filter(
		func(event: MmEvent) -> bool: return (event as UntapEvent).object_id == ogre.id).size(), 0,
		"It was never untapped.")


func test_an_untapped_permanent_keeps_its_stun_counters_through_its_untap_step() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_counters("Daze", STUN, 1)])
	assert_eq(Scenario.cast_and_resolve(engine, "Daze", [MmReference.to_object(_ogre(engine))]), "")
	var ogre: MmGameObject = engine.game_state().object(_ogre(engine))
	assert_false(ogre.is_tapped, "Putting a stun counter taps nothing.")

	assert_eq(Scenario.play_until_step(engine, 4, Step.UPKEEP), "")

	assert_false(ogre.is_tapped)
	assert_eq(ogre.counters_of(STUN), 1, "CR 122.1d: only a permanent that would become untapped loses one.")


func test_an_untap_step_that_leaves_it_tapped_leaves_the_stun_counter() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_frost(), Scenario.free_counters("Daze", STUN, 1)])
	assert_eq(Scenario.cast_and_resolve(engine, "Frost", [MmReference.to_object(_ogre(engine))]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Daze", [MmReference.to_object(_ogre(engine))]), "")
	var ogre: MmGameObject = engine.game_state().object(_ogre(engine))

	assert_eq(Scenario.play_until_step(engine, 4, Step.PRECOMBAT_MAIN), "")

	assert_true(ogre.is_tapped)
	assert_false(ogre.skips_next_untap, "ADR 0092: that untap step used the mark up.")
	assert_eq(ogre.counters_of(STUN), 1, "It did not try to untap it, so no stun counter was removed.")
	assert_eq(Scenario.play_until_step(engine, 6, Step.PRECOMBAT_MAIN), "")
	assert_true(ogre.is_tapped)
	assert_eq(ogre.counters_of(STUN), 0)


func test_stun_counters_change_neither_power_nor_toughness() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_impede("Impede", 2)])

	assert_eq(Scenario.cast_and_resolve(engine, "Impede", [MmReference.to_object(_ogre(engine))]), "")

	var characteristics: MmCharacteristics = engine.game_state().characteristics_of(engine.game_state().object(_ogre(engine)))
	assert_eq(characteristics.power, 3)
	assert_eq(characteristics.toughness, 3)


func test_a_stunned_permanent_is_modified() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_impede()])

	assert_eq(Scenario.cast_and_resolve(engine, "Impede", [MmReference.to_object(_ogre(engine))]), "")

	var modified: ModifiedFilter = ModifiedFilter.new()
	assert_true(modified.matches(engine.game_state(), MmReference.to_object(_ogre(engine)),
		MmEffectContext.new(engine.hero().id, 0)), "CR 700.9: a permanent with any counter on it is modified.")


func test_both_players_see_the_stun_counters_and_a_copy_and_a_replay_keep_them() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_impede("Impede", 2)])

	assert_eq(Scenario.cast_and_resolve(engine, "Impede", [MmReference.to_object(_ogre(engine))]), "")

	for player: MmPlayer in [engine.hero(), engine.villain()]:
		var seen: MmObjectView = _seen(engine.view_for(player), _ogre(engine))
		assert_not_null(seen)
		assert_eq(seen.counters_of(STUN), 2)
	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	assert_eq(copy.game_state().object(_ogre(engine)).counters_of(STUN), 2)
	assert_eq(MmEngine.replay(_setup, engine.decision_log()).fingerprint(), engine.fingerprint())


func test_a_zone_change_leaves_them_behind() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_impede(), Scenario.free_bounce("Bounce")])
	assert_eq(Scenario.cast_and_resolve(engine, "Impede", [MmReference.to_object(_ogre(engine))]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Bounce", [MmReference.to_object(_ogre(engine))]), "")

	var returned: int = Scenario.card_in_hand(engine, engine.villain(), "Ogre")
	assert_ne(returned, -1)
	assert_eq(engine.game_state().object(returned).counters_of(STUN), 0, "ADR 0008: a new object.")


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_stun_counters.tres"
	assert_eq(ResourceSaver.save(Scenario.free_impede("Impede", 3), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var stuns: PutCountersEffect = (loaded.abilities[0] as SpellAbility).effects[1] as PutCountersEffect
	assert_not_null(stuns)
	assert_eq(stuns.kind, STUN)
	DirAccess.remove_absolute(path)


# --- Helpers ---------------------------------------------------------------------------


func _ogre(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.villain().id, "Ogre")


func _seen(view: MmPlayerView, object_id: int) -> MmObjectView:
	for seen: MmObjectView in view.battlefield:
		if seen.id == object_id:
			return seen
	return null


## Stops in the Hero's precombat main phase of Game Turn 3 holding [param hand], with the
## Villain's Ogre cast in Game Turn 2.
func _hero_main(hand: Array[MmCardDefinition]) -> MmEngine:
	var ogre: Array[MmCardDefinition] = [Scenario.creature("Ogre", 3, 3)]
	var hero_permanents: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, ogre, hand)
	_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, ogre, hand,
		[] as Array[MmCardDefinition], 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
