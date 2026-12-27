extends GutTest
## Gaining control (CR 613.1b, ADR 0109), as Mind Flayer's "When this creature enters, gain
## control of target creature for as long as you control this creature." says. Control is
## worked out in layer 2, from the owner and the control effects in timestamp order, and
## brought up to date right after each batch: a permanent whose controller changes is
## summoning sick again (CR 302.6) and leaves combat (CR 506.4). "For as long as you control
## this creature" ends once its controller no longer controls the Flayer, and never comes
## back; already over as the effect would begin, it does nothing (CR 611.2b). A card
## returned "to the battlefield under your control", as Nephalia Smuggler's is, needs no
## control effect: you control it from then on, whoever owns it (CR 110.2). The Villain's
## Ogre is cast in Game Turn 2, so the Hero's turns are the odd ones.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_the_flayer_takes_the_villains_creature_which_is_summoning_sick_for_its_new_controller() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer()])

	_cast_flayer_at(engine, _ogre(engine))

	var ogre: MmGameObject = engine.game_state().object(_ogre(engine))
	assert_eq(ogre.controller_id, engine.hero().id)
	assert_eq(ogre.owner_id, engine.villain().id, "Control is not ownership.")
	assert_true(engine.game_state().is_summoning_sick(ogre), "CR 302.6: the Hero has not controlled it since their turn began.")
	assert_eq(Scenario.events_of(engine, ControlChangedEvent).size(), 1)


func test_its_new_controller_untaps_it_and_may_attack_with_it_on_their_next_turn() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer(), Scenario.free_tap("Tap")])
	_cast_flayer_at(engine, _ogre(engine))
	assert_eq(Scenario.cast_and_resolve(engine, "Tap", [MmReference.to_object(_ogre(engine))]), "")
	var ogre: MmGameObject = engine.game_state().object(_ogre(engine))

	assert_eq(Scenario.play_until_step(engine, 4, Step.PRECOMBAT_MAIN), "")
	assert_true(ogre.is_tapped, "The Villain's untap step is not its controller's.")
	assert_eq(Scenario.play_until_step(engine, 5, Step.DECLARE_ATTACKERS), "")

	assert_false(ogre.is_tapped)
	assert_false(engine.game_state().is_summoning_sick(ogre))
	assert_eq(Scenario.declare_attackers(engine, [ogre.id]), "")
	assert_true(engine.game_state().combat.is_attacking(ogre.id))


func test_control_goes_back_at_once_when_the_flayer_leaves_the_battlefield() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer(), Scenario.free_bounce("Bounce")])
	_cast_flayer_at(engine, _ogre(engine))

	assert_eq(Scenario.cast_and_resolve(engine, "Bounce", [MmReference.to_object(_flayer(engine))]), "")

	var ogre: MmGameObject = engine.game_state().object(_ogre(engine))
	assert_eq(ogre.controller_id, engine.villain().id)
	assert_true(engine.game_state().is_summoning_sick(ogre), "CR 302.6: the Villain's control began again.")
	assert_true(engine.game_state().continuous_effects.is_empty(), "CR 611.2b: the effect has ended.")


func test_nothing_changes_when_the_flayer_is_gone_before_its_trigger_resolves() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer(), Scenario.free_bounce("Bounce")])
	assert_eq(Scenario.cast_and_resolve(engine, "Flayer"), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(_ogre(engine))), "")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Bounce"),
		[MmReference.to_object(_flayer(engine))]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.game_state().object(_ogre(engine)).controller_id, engine.villain().id)
	assert_eq(Scenario.events_of(engine, ControlChangedEvent).size(), 0, "CR 611.2b: it did nothing.")


func test_a_stolen_attacker_leaves_combat_when_control_goes_back() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer(), Scenario.free_destroy("Doom")])
	_cast_flayer_at(engine, _ogre(engine))
	assert_eq(Scenario.play_until_step(engine, 5, Step.DECLARE_ATTACKERS), "")
	assert_eq(Scenario.declare_attackers(engine, [_ogre(engine)]), "")
	assert_eq(Scenario.pass_until_step(engine, Step.DECLARE_BLOCKERS), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(_flayer(engine))]), "")

	assert_eq(engine.game_state().object(_ogre(engine)).controller_id, engine.villain().id)
	assert_false(engine.game_state().combat.is_attacking(_ogre(engine)), "CR 506.4: it was removed from combat.")


func test_a_stolen_creature_that_dies_goes_to_its_owners_graveyard() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer(), Scenario.free_destroy("Doom")])
	_cast_flayer_at(engine, _ogre(engine))

	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(_ogre(engine))]), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1)
	assert_eq(Scenario.card_in_graveyard(engine, engine.hero(), "Ogre"), -1)


func test_the_newer_control_effect_wins_and_the_older_takes_over_when_it_ends() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer()])
	_cast_flayer_at(engine, _ogre(engine))
	var state: MmGameState = engine.game_state()
	var ogre: MmGameObject = state.object(_ogre(engine))
	var back: ChangeControlContinuousEffect = ChangeControlContinuousEffect.new()
	back.affected = Scenario.targeted(0)
	var created: ContinuousEffectCreatedEvent = ContinuousEffectCreatedEvent.new(back, engine.villain().id, ogre.id,
		ogre.card_id, [ogre.id], [], CreateContinuousEffect.Duration.INDEFINITELY)

	state.perform(created)

	assert_eq(ogre.controller_id, engine.villain().id, "CR 613.7: the later timestamp wins.")
	state.perform(ContinuousEffectEndedEvent.new(created.active.timestamp))
	assert_eq(ogre.controller_id, engine.hero().id, "The Flayer's effect still applies.")


func test_both_players_see_who_controls_it_and_a_copy_and_a_replay_keep_it() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer()])

	_cast_flayer_at(engine, _ogre(engine))

	for player: MmPlayer in [engine.hero(), engine.villain()]:
		var seen: MmObjectView = Scenario.seen(engine.view_for(player), _ogre(engine))
		assert_eq(seen.controller_id, engine.hero().id)
	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	assert_eq(copy.game_state().object(_ogre(engine)).controller_id, engine.hero().id)
	assert_eq(MmEngine.replay(_setup, engine.decision_log()).fingerprint(), engine.fingerprint())


func test_a_stolen_creature_returned_under_your_control_stays_yours_once_the_flayer_leaves() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer(), _blink(true), Scenario.free_bounce("Bounce")])
	_cast_flayer_at(engine, _ogre(engine))
	var stolen: int = _ogre(engine)

	assert_eq(Scenario.cast_and_resolve(engine, "Blink", [MmReference.to_object(stolen)]), "")

	var returned: MmGameObject = engine.game_state().object(_ogre(engine))
	assert_ne(returned.id, stolen, "ADR 0008: a new object, which the Flayer never took.")
	assert_eq(returned.controller_id, engine.hero().id)
	assert_eq(returned.owner_id, engine.villain().id, "Control is not ownership.")
	assert_true(engine.game_state().is_summoning_sick(returned), "CR 302.6")
	assert_eq(Scenario.cast_and_resolve(engine, "Bounce", [MmReference.to_object(_flayer(engine))]), "")
	assert_eq(returned.controller_id, engine.hero().id, "CR 110.2: whoever it entered under controls it.")


func test_returned_under_its_owners_control_it_goes_back_to_its_owner() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer(), _blink(false)])
	_cast_flayer_at(engine, _ogre(engine))

	assert_eq(Scenario.cast_and_resolve(engine, "Blink", [MmReference.to_object(_ogre(engine))]), "")

	assert_eq(engine.game_state().object(_ogre(engine)).controller_id, engine.villain().id)


func test_a_creature_returned_under_your_control_still_dies_to_its_owners_graveyard() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer(), _blink(true), Scenario.free_destroy("Doom")])
	_cast_flayer_at(engine, _ogre(engine))
	assert_eq(Scenario.cast_and_resolve(engine, "Blink", [MmReference.to_object(_ogre(engine))]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(_ogre(engine))]), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1)
	assert_eq(Scenario.card_in_graveyard(engine, engine.hero(), "Ogre"), -1)


func test_a_creature_returned_under_your_control_enters_as_a_creature_you_control() -> void:
	# CR 614.12: "each creature you control enters with an additional +1/+1 counter on it".
	var engine: MmEngine = _hero_main([Scenario.flayer(), Scenario.free_muster(), _blink(true)])
	_cast_flayer_at(engine, _ogre(engine))
	assert_eq(Scenario.cast_and_resolve(engine, "Muster"), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Blink", [MmReference.to_object(_ogre(engine))]), "")

	assert_eq(engine.game_state().object(_ogre(engine)).counters_of(MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1)


func test_a_control_effect_on_a_creature_returned_under_your_control_ends_back_with_you() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer(), _blink(true)])
	_cast_flayer_at(engine, _ogre(engine))
	assert_eq(Scenario.cast_and_resolve(engine, "Blink", [MmReference.to_object(_ogre(engine))]), "")
	var state: MmGameState = engine.game_state()
	var ogre: MmGameObject = state.object(_ogre(engine))
	var taken: ChangeControlContinuousEffect = ChangeControlContinuousEffect.new()
	taken.affected = Scenario.targeted(0)
	var created: ContinuousEffectCreatedEvent = ContinuousEffectCreatedEvent.new(taken, engine.villain().id, ogre.id,
		ogre.card_id, [ogre.id], [], CreateContinuousEffect.Duration.INDEFINITELY)
	state.perform(created)
	assert_eq(ogre.controller_id, engine.villain().id)

	state.perform(ContinuousEffectEndedEvent.new(created.active.timestamp))

	assert_eq(ogre.controller_id, engine.hero().id, "The player it entered under, not its owner.")


func test_a_copy_and_a_replay_keep_a_creature_returned_under_your_control() -> void:
	var engine: MmEngine = _hero_main([Scenario.flayer(), _blink(true), Scenario.free_bounce("Bounce")])
	_cast_flayer_at(engine, _ogre(engine))
	assert_eq(Scenario.cast_and_resolve(engine, "Blink", [MmReference.to_object(_ogre(engine))]), "")

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	assert_eq(Scenario.cast_and_resolve(copy, "Bounce", [MmReference.to_object(_flayer(copy))]), "")

	assert_eq(copy.game_state().object(_ogre(copy)).controller_id, engine.hero().id)
	assert_eq(MmEngine.replay(_setup, engine.decision_log()).fingerprint(), engine.fingerprint())


func test_under_your_control_is_saved_with_its_card() -> void:
	for loaded: MmCardDefinition in Scenario.saved_and_loaded(_blink(true), "test_gaining_control"):
		var back: ReturnToBattlefieldEffect = (loaded.abilities[0] as SpellAbility).effects[1] as ReturnToBattlefieldEffect
		assert_true(back.under_your_control)


func test_it_is_saved_with_its_card() -> void:
	var saved: Array[MmCardDefinition] = Scenario.saved_and_loaded(
		Scenario.flayer(), "test_gaining_control")

	for loaded: MmCardDefinition in saved:
		var created: CreateContinuousEffect = (loaded.abilities[0] as TriggeredAbility).effects[0] as CreateContinuousEffect
		assert_true(created.continuous is ChangeControlContinuousEffect)
		assert_eq(created.duration, CreateContinuousEffect.Duration.FOR_AS_LONG_AS_YOU_CONTROL_SOURCE)


# --- Helpers ---------------------------------------------------------------------------


## An instant costing {0}: "Exile target creature, then return that card to the battlefield
## under your control.", or "... under its owner's control." unless [param is_yours].
func _blink(is_yours: bool) -> MmCardDefinition:
	var back: ReturnToBattlefieldEffect = Scenario.return_to_battlefield(ExiledWithSourceSelection.new())
	back.under_your_control = is_yours
	return Scenario.instant("Blink", Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))],
		[Scenario.exile(Scenario.targeted(0)), back])


## Casts the Flayer from the Hero's hand and aims its trigger at [param target_id].
func _cast_flayer_at(engine: MmEngine, target_id: int) -> void:
	assert_eq(Scenario.cast_and_resolve(engine, "Flayer"), "")
	assert_true(engine.pending_decision() is ChooseTargetDecision, "The trigger's target.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(target_id)), "")
	assert_eq(Scenario.resolve_stack(engine), "")


func _ogre(engine: MmEngine) -> int:
	return _on_battlefield(engine, "Ogre")


func _flayer(engine: MmEngine) -> int:
	return _on_battlefield(engine, "Flayer")


## The permanent named [param card_name], whoever controls it, or -1.
func _on_battlefield(engine: MmEngine, card_name: String) -> int:
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		if engine.game_state().characteristics_of(permanent).name == card_name:
			return permanent.id
	return -1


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
