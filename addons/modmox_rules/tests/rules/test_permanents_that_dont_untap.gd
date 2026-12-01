extends GutTest
## "Enchanted creature doesn't untap during its controller's untap step." (CR 502.3), as
## Dramatic Accusation says: DoesntUntapAbility keeps a permanent tapped through every untap
## step of its controller for as long as it has the ability, unlike a Skipped Untap, which
## only the next one uses (ADR 0092's second addendum). Anything else may still untap it, and
## a stun counter on it is never removed, since it would never untap (CR 122.1d). Its
## "{U}{U}: Shuffle enchanted creature into its owner's library." puts the creature into its
## owner's library and shuffles it (CR 701.24). Accusation is an Aura costing {0} with those
## abilities, its last at {0}. The Villain's Ogre is cast in Game Turn 2, so the Villain's
## untap steps are in even Game Turns.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const Reason := ZoneChangeEvent.Reason


func test_it_stays_tapped_through_every_untap_step_of_its_controller() -> void:
	var engine: MmEngine = _hero_main([Scenario.accusation()])

	assert_eq(Scenario.cast_and_resolve(engine, "Accusation", [MmReference.to_object(_ogre(engine))]), "")
	Scenario.resolve_stack(engine)

	var ogre: MmGameObject = engine.game_state().object(_ogre(engine))
	assert_true(ogre.is_tapped, "Its enters trigger tapped it.")
	assert_eq(Scenario.play_until_step(engine, 4, Step.PRECOMBAT_MAIN), "")
	assert_true(ogre.is_tapped, "CR 502.3")
	assert_eq(Scenario.play_until_step(engine, 6, Step.PRECOMBAT_MAIN), "")
	assert_true(ogre.is_tapped, "Every untap step, not only the next.")


func test_once_the_aura_is_gone_it_untaps_in_its_next_untap_step() -> void:
	var engine: MmEngine = _hero_main([Scenario.accusation(), Scenario.free_disenchant("Disenchant")])
	assert_eq(Scenario.cast_and_resolve(engine, "Accusation", [MmReference.to_object(_ogre(engine))]), "")
	Scenario.resolve_stack(engine)
	var accusation: int = Scenario.permanent_named(engine, engine.hero().id, "Accusation")

	assert_eq(Scenario.cast_and_resolve(engine, "Disenchant", [MmReference.to_object(accusation)]), "")

	assert_eq(Scenario.play_until_step(engine, 4, Step.PRECOMBAT_MAIN), "")
	assert_false(engine.game_state().object(_ogre(engine)).is_tapped)


func test_an_untap_effect_still_untaps_it() -> void:
	var engine: MmEngine = _hero_main([Scenario.accusation(), Scenario.free_untap("Untap")])
	assert_eq(Scenario.cast_and_resolve(engine, "Accusation", [MmReference.to_object(_ogre(engine))]), "")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.cast_and_resolve(engine, "Untap", [MmReference.to_object(_ogre(engine))]), "")

	assert_false(engine.game_state().object(_ogre(engine)).is_tapped, "Only the untap step is kept from untapping it.")


func test_a_stun_counter_on_it_stays_on() -> void:
	# CR 122.1d: a stun counter is removed only instead of untapping, which it never does.
	var engine: MmEngine = _hero_main([Scenario.accusation(), Scenario.free_counters("Stun", MmCounter.Kind.STUN, 1)])
	assert_eq(Scenario.cast_and_resolve(engine, "Accusation", [MmReference.to_object(_ogre(engine))]), "")
	Scenario.resolve_stack(engine)
	assert_eq(Scenario.cast_and_resolve(engine, "Stun", [MmReference.to_object(_ogre(engine))]), "")

	assert_eq(Scenario.play_until_step(engine, 4, Step.PRECOMBAT_MAIN), "")

	assert_eq(Scenario.counters_on(engine, _ogre(engine), MmCounter.Kind.STUN), 1)
	assert_true(engine.game_state().object(_ogre(engine)).is_tapped)


func test_its_ability_shuffles_the_creature_into_its_owners_library() -> void:
	var engine: MmEngine = _hero_main([Scenario.accusation()])
	assert_eq(Scenario.cast_and_resolve(engine, "Accusation", [MmReference.to_object(_ogre(engine))]), "")
	Scenario.resolve_stack(engine)
	var accusation: int = Scenario.permanent_named(engine, engine.hero().id, "Accusation")
	var size: int = engine.villain().library.size()
	var shuffles: int = Scenario.events_of(engine, ShuffleEvent).size()

	assert_eq(Scenario.activate(engine, accusation), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_ogre(engine), -1)
	assert_eq(engine.villain().library.size(), size + 1, "Its owner's library.")
	var moves: Array[MmEvent] = Scenario.events_of(engine, ZoneChangeEvent)
	var moved: ZoneChangeEvent = moves.filter(func(event: MmEvent) -> bool:
		return (event as ZoneChangeEvent).reason == Reason.SHUFFLE_INTO_LIBRARY).back() as ZoneChangeEvent
	assert_eq([moved.from_zone_kind, moved.to_zone_kind, moved.to_owner_id],
		[MmZone.Kind.BATTLEFIELD, MmZone.Kind.LIBRARY, engine.villain().id])
	var shuffled: Array[MmEvent] = Scenario.events_of(engine, ShuffleEvent)
	assert_eq(shuffled.size(), shuffles + 1, "CR 701.24: the library is shuffled.")
	assert_eq((shuffled.back() as ShuffleEvent).owner_id, engine.villain().id)
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Accusation"), -1, "CR 704.5m: its Aura is left on nothing.")


func test_a_token_shuffled_into_a_library_ceases_to_exist() -> void:
	# CR 111.7, 704.5d: a token that leaves the battlefield is gone once state-based actions see it.
	var engine: MmEngine = _hero_main([Scenario.free_tokens("Cats", Scenario.cat()), Scenario.accusation()])
	assert_eq(Scenario.cast_and_resolve(engine, "Cats"), "")
	var cat: int = Scenario.tokens_on_battlefield(engine)[0]
	assert_eq(Scenario.cast_and_resolve(engine, "Accusation", [MmReference.to_object(cat)]), "")
	Scenario.resolve_stack(engine)
	var size: int = engine.hero().library.size()

	assert_eq(Scenario.activate(engine, Scenario.permanent_named(engine, engine.hero().id, "Accusation")), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_true(Scenario.tokens_on_battlefield(engine).is_empty())
	assert_eq(engine.hero().library.size(), size, "Nothing is left in the library.")


## Stops in the Hero's precombat main phase of Game Turn 3 holding [param hand], with the
## Villain's Ogre cast in Game Turn 2.
func _hero_main(hand: Array[MmCardDefinition]) -> MmEngine:
	var ogre: Array[MmCardDefinition] = [Scenario.creature("Ogre", 3, 3)]
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(no_cards, ogre, hand)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, no_cards, ogre, hand, no_cards, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


## The Villain's Ogre on the battlefield, or -1.
func _ogre(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.villain().id, "Ogre")
