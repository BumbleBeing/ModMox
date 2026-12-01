extends GutTest
## "If a creature would die this turn, exile it instead" (CR 614.1a), as Malicious
## Malfunction says: an ExileInsteadOfDyingEffect creates a replacement effect that lasts the
## turn, and a creature that would be put into a graveyard from the battlefield (CR 700.4) is
## exiled instead, whatever puts it there. "A creature" is matched as it would die, so it
## reaches creatures that arrived after the effect resolved (CR 611.2c); "target creature" is
## locked to that one.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step

## The setup _hero_main() last started from, for a replay.
var _last_setup: MmEncounterSetup = null


func test_a_creature_its_minus_two_kills_is_exiled_instead() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [Scenario.free_malfunction()],
		[Scenario.creature("Wolf", 2, 2), Scenario.creature("Ogre", 3, 3)])

	assert_eq(Scenario.cast_and_resolve(engine, "Malfunction"), "")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Bear"), -1)
	assert_ne(Scenario.card_in_exile(engine, engine.villain(), "Wolf"), -1)
	assert_eq(Scenario.card_in_graveyard(engine, engine.hero(), "Bear"), -1, "CR 704.5f: it never reached the graveyard.")
	assert_eq(Scenario.card_in_graveyard(engine, engine.villain(), "Wolf"), -1)
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Ogre"), -1, "A 3/3 survives as a 1/1.")


func test_a_creature_destroyed_later_that_turn_is_exiled() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_malfunction(), Scenario.free_destroy("Murder")],
		[Scenario.creature("Ogre", 3, 3)])
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")
	assert_eq(Scenario.cast_and_resolve(engine, "Malfunction"), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Murder", [MmReference.to_object(ogre)]), "")

	assert_ne(Scenario.card_in_exile(engine, engine.villain(), "Ogre"), -1)
	assert_eq(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1)


func test_a_creature_sacrificed_that_turn_is_exiled() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_malfunction(), Scenario.free_edict("Edict")],
		[Scenario.creature("Ogre", 3, 3)])
	assert_eq(Scenario.cast_and_resolve(engine, "Malfunction"), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Edict"), "")

	assert_ne(Scenario.card_in_exile(engine, engine.villain(), "Ogre"), -1)
	assert_eq(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1)


func test_a_creature_that_arrives_afterward_is_exiled_too() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_malfunction(), Scenario.creature("Latecomer", 1, 1),
		Scenario.free_destroy("Murder")])
	assert_eq(Scenario.cast_and_resolve(engine, "Malfunction"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Latecomer"), "")
	var latecomer: int = Scenario.permanent_named(engine, engine.hero().id, "Latecomer")
	assert_ne(latecomer, -1, "CR 611.2c: the -1/-1 never reached it.")

	assert_eq(Scenario.cast_and_resolve(engine, "Murder", [MmReference.to_object(latecomer)]), "")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Latecomer"), -1, "CR 611.2c: the rule reaches it.")


func test_a_creature_that_dies_once_the_turn_ends_goes_to_the_graveyard() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_malfunction(), Scenario.free_destroy("Murder")],
		[Scenario.creature("Ogre", 3, 3)])
	assert_eq(Scenario.cast_and_resolve(engine, "Malfunction"), "")
	assert_eq(Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN), "")
	assert_eq(engine.game_state().replacement_effects.size(), 0, "It lasted the turn only.")
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")

	assert_eq(Scenario.cast_and_resolve(engine, "Murder", [MmReference.to_object(ogre)]), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1)


func test_an_exiled_creatures_dies_ability_does_not_trigger() -> void:
	var mourner: MmCardDefinition = Scenario.creature("Mourner", 2, 2,
		[Scenario.triggered(Scenario.dies(IsSourceFilter.new()), [Scenario.gain_life(1, Scenario.you())])])
	var engine: MmEngine = _hero_main([mourner], [Scenario.free_malfunction()])

	assert_eq(Scenario.cast_and_resolve(engine, "Malfunction"), "")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Mourner"), -1)
	assert_eq(Scenario.triggers_of(engine, "Mourner"), 0, "CR 700.4: it never died.")


func test_a_noncreature_permanent_destroyed_that_turn_goes_to_the_graveyard() -> void:
	var shatter: MmCardDefinition = Scenario.instant("Shatter", Scenario.mana_cost(0),
		[Scenario.target(Scenario.of_type(MmCardTypes.CardType.ARTIFACT))], [Scenario.destroy(Scenario.targeted(0))])
	var engine: MmEngine = _hero_main([], [Scenario.free_malfunction(), shatter], [Scenario.artifact("Trinket", [])])
	var trinket: int = Scenario.permanent_named(engine, engine.villain().id, "Trinket")
	assert_eq(Scenario.cast_and_resolve(engine, "Malfunction"), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Shatter", [MmReference.to_object(trinket)]), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Trinket"), -1, "CR 700.4: only a creature dies.")


func test_target_creature_is_the_only_one_exiled() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_last_rites(), Scenario.free_destroy("Murder"),
		Scenario.free_destroy("Slay")], [Scenario.creature("Ogre", 3, 3), Scenario.creature("Wolf", 2, 2)])
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")
	assert_eq(Scenario.cast_and_resolve(engine, "Last Rites", [MmReference.to_object(ogre)]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Murder", [MmReference.to_object(ogre)]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Slay", [MmReference.to_object(wolf)]), "")

	assert_ne(Scenario.card_in_exile(engine, engine.villain(), "Ogre"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Wolf"), -1)


func test_two_of_them_exile_a_creature_without_asking() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)],
		[Scenario.free_malfunction("First", 1), Scenario.free_malfunction("Second", 1)])
	assert_eq(Scenario.cast_and_resolve(engine, "First"), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Second"), "", "Interchangeable effects are applied without a choice (A146).")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Bear"), -1)


func test_copies_and_replays_keep_it() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_malfunction()], [Scenario.creature("Ogre", 3, 3)])
	var setup: MmEncounterSetup = _last_setup
	assert_eq(Scenario.cast_and_resolve(engine, "Malfunction"), "")

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	var replayed: MmEngine = MmEngine.replay(setup, engine.decision_log())

	assert_eq(copy.game_state().replacement_effects.size(), 1)
	assert_true(copy.game_state().replacement_effects[0].effect is ExileInsteadOfDyingReplacementEffect)
	assert_eq(replayed.fingerprint(), engine.fingerprint())


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_exile_instead_of_dying.tres"
	assert_eq(ResourceSaver.save(Scenario.free_malfunction(), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var effect: ExileInsteadOfDyingEffect = (loaded.abilities[0] as SpellAbility).effects[1] as ExileInsteadOfDyingEffect
	assert_not_null(effect)
	assert_true(effect.affected is EachSelection)
	DirAccess.remove_absolute(path)


# --- Helpers ---------------------------------------------------------------------------


## The Hero in their first main phase of Game Turn 3, [param hero_permanents] and
## [param villain_permanents] on the battlefield, holding [param hand].
func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition],
		villain_permanents: Array[MmCardDefinition] = []) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents, hand)
	_last_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, hand, no_cards, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
