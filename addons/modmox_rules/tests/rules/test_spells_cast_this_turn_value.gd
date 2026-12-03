extends GutTest
## The Value "the number of spells [players] have cast this turn" (engine ADR 0095's third
## addendum), as Reverberating Summons's "At the beginning of each combat, if you've cast two
## or more spells this turn, this enchantment becomes a 3/3 Monk creature with haste in
## addition to its other types until end of turn." It reads the count each player keeps of
## the spells they cast this turn (MmPlayer.spells_cast_this_turn), from wherever each was
## cast and never a copy (CR 601.2i, 707.10), which a new turn clears. Summons is an
## enchantment costing {0} with that ability.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_after_two_spells_it_becomes_a_three_three_monk_with_haste_as_combat_begins() -> void:
	var engine: MmEngine = _hero_main([Scenario.summons()], [_gift("Gift"), _gift("Second Gift")])
	var summons: int = Scenario.permanent_named(engine, engine.hero().id, "Summons")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Second Gift"), "")
	assert_false(Scenario.now(engine, summons).has_card_type(MmCardTypes.CardType.CREATURE), "Not before combat begins.")

	assert_eq(Scenario.play_until_step(engine, 3, Step.BEGINNING_OF_COMBAT), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var now: MmCharacteristics = Scenario.now(engine, summons)
	assert_true(now.has_card_type(MmCardTypes.CardType.CREATURE))
	assert_true(now.has_card_type(MmCardTypes.CardType.ENCHANTMENT), "In addition to its other types.")
	assert_true(now.has_subtype("Monk"))
	assert_eq(Scenario.pt(engine, summons), [3, 3])
	assert_true(now.has_ability(HasteAbility))


func test_after_one_spell_it_does_not_trigger() -> void:
	# CR 603.4: an intervening "if" false as combat begins.
	var engine: MmEngine = _hero_main([Scenario.summons()], [_gift("Gift")])
	var summons: int = Scenario.permanent_named(engine, engine.hero().id, "Summons")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")

	assert_eq(Scenario.play_until_step(engine, 3, Step.BEGINNING_OF_COMBAT), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Summons"), 0)
	assert_false(Scenario.now(engine, summons).has_card_type(MmCardTypes.CardType.CREATURE))


func test_it_is_an_enchantment_alone_again_once_the_turn_ends() -> void:
	var engine: MmEngine = _hero_main([Scenario.summons()], [_gift("Gift"), _gift("Second Gift")])
	var summons: int = Scenario.permanent_named(engine, engine.hero().id, "Summons")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Second Gift"), "")
	assert_eq(Scenario.play_until_step(engine, 3, Step.BEGINNING_OF_COMBAT), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.play_until_step(engine, 4, Step.UPKEEP), "")

	assert_false(Scenario.now(engine, summons).has_card_type(MmCardTypes.CardType.CREATURE))


func test_it_counts_only_the_spells_its_players_cast() -> void:
	var engine: MmEngine = _hero_main([], [_gift("Gift"), _gift("Second Gift")])
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Second Gift"), "")
	var context: MmEffectContext = MmEffectContext.new(engine.villain().id, 0)

	assert_eq(Scenario.spells_cast_this_turn().evaluate(engine.game_state(), context), 0, "The Villain cast nothing.")
	assert_eq(Scenario.spells_cast_this_turn(EachOpponentSelection.new()).evaluate(engine.game_state(), context), 2)


func test_a_copy_of_a_spell_was_not_cast() -> void:
	# CR 707.10: Twin and the Gift are two spells cast; the copy is not a third.
	var engine: MmEngine = _hero_main([], [_gift("Gift"), Scenario.free_twin()])
	var gift: int = Scenario.card_in_hand(engine, engine.hero(), "Gift")
	assert_eq(Scenario.cast(engine, gift), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Twin"),
		[MmReference.to_object(Scenario.stack_ids(engine)[0])]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, 0)
	assert_eq(Scenario.spells_cast_this_turn().evaluate(engine.game_state(), context), 2)


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_spells_cast_this_turn_value.tres"
	assert_eq(ResourceSaver.save(Scenario.summons(), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var condition: ValueAtLeastCondition = (loaded.abilities[0] as TriggeredAbility).condition as ValueAtLeastCondition
	assert_eq(condition.amount, 2)
	assert_true((condition.value as SpellsCastThisTurnValue).players is YouSelection)
	DirAccess.remove_absolute(path)


# --- Helpers ---------------------------------------------------------------------------


## An instant costing {0}: "You gain 1 life."
func _gift(card_name: String) -> MmCardDefinition:
	return Scenario.instant(card_name, Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])


## The Hero in their first main phase of Game Turn 3 with [param hero_permanents] cast on
## Game Turn 1, holding [param hand].
func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
