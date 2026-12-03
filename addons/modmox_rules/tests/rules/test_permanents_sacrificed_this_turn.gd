extends GutTest
## The Value "the number of permanents [players] sacrificed this turn" (engine ADR 0095's
## second addendum), as Sawblade Skinripper's "At the beginning of your end step, if you
## sacrificed one or more permanents this turn, this creature deals that much damage to any
## target." It reads the count each player keeps of the permanents they sacrificed this
## turn (MmPlayer.permanents_sacrificed_this_turn), as a cost or by an effect, wherever each
## went (CR 701.21a), which a new turn clears. Poacher is a 2/4 costing {0} with Bushmeat
## Poacher's ability at {0}: "{0}, {T}, Sacrifice another creature: You gain life equal to
## the sacrificed creature's toughness. Draw a card." Ripper is a 1/1 costing {0} with "At
## the beginning of your end step, if you sacrificed one or more permanents this turn, this
## creature deals X damage to each opponent, where X is the number of permanents you
## sacrificed this turn."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const NO_CARDS: Array[MmCardDefinition] = []


func test_a_permanent_sacrificed_as_a_cost_counts_for_the_player_who_sacrificed_it() -> void:
	var engine: MmEngine = _hero_main([Scenario.poacher(), Scenario.creature("Wall", 1, 3)], [])
	assert_eq(_sacrificed(engine.hero()), 0)

	assert_eq(_activate_poacher(engine, "Wall"), "")

	assert_eq(_sacrificed(engine.hero()), 1, "Counted as the cost is paid.")
	assert_eq(_sacrificed(engine.villain()), 0)


func test_a_permanent_sacrificed_by_an_effect_counts_for_the_player_who_sacrificed_it() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_edict()])

	assert_eq(Scenario.cast_and_resolve(engine, "Edict"), "")

	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Their Bear"), -1, "The Villain sacrificed the Bear.")
	assert_eq(_sacrificed(engine.villain()), 1)
	assert_eq(_sacrificed(engine.hero()), 0, "The Hero cast the Edict but sacrificed nothing.")


func test_each_permanent_sacrificed_counts_a_token_among_them() -> void:
	var engine: MmEngine = _hero_main([Scenario.poacher(), Scenario.creature("Wall", 1, 3)],
		[Scenario.free_tokens("Tokens", Scenario.cat())])
	assert_eq(Scenario.cast_and_resolve(engine, "Tokens"), "")
	var cat: int = Scenario.tokens_on_battlefield(engine)[0]

	assert_eq(_activate_poacher_sacrificing(engine, cat), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_sacrificed(engine.hero()), 1, "CR 111.7: a token sacrificed is a permanent sacrificed.")


func test_a_permanent_destroyed_or_dead_of_no_toughness_was_not_sacrificed() -> void:
	# CR 701.8 and 704.5f put a permanent into its owner's graveyard without a sacrifice.
	var engine: MmEngine = _hero_main([Scenario.creature("Wall", 1, 3), Scenario.creature("Bear", 2, 2)],
		[Scenario.free_destroy("Murder"), _wither()])
	var wall: int = Scenario.permanent_named(engine, engine.hero().id, "Wall")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")

	assert_eq(Scenario.cast_and_resolve(engine, "Murder", [MmReference.to_object(wall)]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Wither", [MmReference.to_object(bear)]), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Wall"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Bear"), -1)
	assert_eq(_sacrificed(engine.hero()), 0)


func test_a_permanent_sacrificed_and_exiled_instead_was_still_sacrificed() -> void:
	# CR 701.21a: to sacrifice is to move it to its owner's graveyard; a replacement effect
	# sending it elsewhere still leaves it sacrificed.
	var engine: MmEngine = _hero_main([Scenario.poacher(), Scenario.creature("Wall", 1, 3)], [Scenario.free_last_rites()])
	var wall: int = Scenario.permanent_named(engine, engine.hero().id, "Wall")
	assert_eq(Scenario.cast_and_resolve(engine, "Last Rites", [MmReference.to_object(wall)]), "")

	assert_eq(_activate_poacher(engine, "Wall"), "")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Wall"), -1, "Exiled instead.")
	assert_eq(_sacrificed(engine.hero()), 1)


func test_a_new_turn_forgets_the_permanents_sacrificed() -> void:
	var engine: MmEngine = _hero_main([Scenario.poacher(), Scenario.creature("Wall", 1, 3)], [])
	assert_eq(_activate_poacher(engine, "Wall"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.play_until_step(engine, 4, Step.UPKEEP), "")

	assert_eq(_sacrificed(engine.hero()), 0)


func test_a_copy_of_the_game_state_keeps_the_count() -> void:
	var engine: MmEngine = _hero_main([Scenario.poacher(), Scenario.creature("Wall", 1, 3)], [])
	assert_eq(_activate_poacher(engine, "Wall"), "")

	var copy: MmGameState = engine.game_state().duplicate_state()

	assert_eq(copy.player(engine.hero().id).permanents_sacrificed_this_turn, 1)


func test_it_counts_only_the_permanents_its_players_sacrificed() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_edict()])
	assert_eq(Scenario.cast_and_resolve(engine, "Edict"), "")
	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, 0)

	assert_eq(Scenario.permanents_sacrificed_this_turn().evaluate(engine.game_state(), context), 0, "You sacrificed nothing.")
	assert_eq(Scenario.permanents_sacrificed_this_turn(EachOpponentSelection.new()).evaluate(engine.game_state(), context), 1)


func test_with_nothing_sacrificed_its_end_step_ability_does_not_trigger() -> void:
	# CR 603.4: an intervening "if" false as the end step begins.
	var engine: MmEngine = _hero_main([Scenario.ripper()], [])
	var life: int = engine.villain().life

	assert_eq(Scenario.play_until_step(engine, 3, Step.END), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Ripper"), 0)
	assert_eq(engine.villain().life, life)


func test_its_end_step_ability_deals_damage_equal_to_the_permanents_sacrificed() -> void:
	var engine: MmEngine = _hero_main([Scenario.ripper(), Scenario.poacher(), Scenario.creature("Wall", 1, 3)],
		[Scenario.free_tokens("Tokens", Scenario.thopter()), _offering()])
	var life: int = engine.villain().life
	assert_eq(_activate_poacher(engine, "Wall"), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Tokens"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Offering"), "")
	assert_eq(Scenario.tokens_on_battlefield(engine), [] as Array[int], "The Thopter was sacrificed.")

	assert_eq(Scenario.play_until_step(engine, 3, Step.END), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Ripper"), 1)
	assert_eq(engine.villain().life, life - 2, "The Wall and the Thopter.")


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_permanents_sacrificed_this_turn.tres"
	assert_eq(ResourceSaver.save(Scenario.ripper(), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var condition: ValueAtLeastCondition = (loaded.abilities[0] as TriggeredAbility).condition as ValueAtLeastCondition
	assert_eq(condition.amount, 1)
	assert_true((condition.value as PermanentsSacrificedThisTurnValue).players is YouSelection)
	DirAccess.remove_absolute(path)


# --- Helpers ---------------------------------------------------------------------------


## The permanents [param player] has sacrificed this turn.
func _sacrificed(player: MmPlayer) -> int:
	return player.permanents_sacrificed_this_turn


## Activates the Poacher, sacrificing the Hero's creature named [param card_name] for it.
func _activate_poacher(engine: MmEngine, card_name: String) -> String:
	return _activate_poacher_sacrificing(engine, Scenario.permanent_named(engine, engine.hero().id, card_name))


## Activates the Poacher, sacrificing [param sacrificed] for it.
func _activate_poacher_sacrificing(engine: MmEngine, sacrificed: int) -> String:
	var error: String = Scenario.activate(engine, Scenario.permanent_named(engine, engine.hero().id, "Poacher"))
	if error != "":
		return error
	if not engine.pending_decision() is ChoosePermanentsDecision:
		return "No sacrifice was asked."
	return engine.submit([sacrificed])


## An instant costing {0}: "Sacrifice an artifact."
func _offering() -> MmCardDefinition:
	return Scenario.instant("Offering", Scenario.mana_cost(0), [], [Scenario.sacrifice(Scenario.you(),
		Scenario.of_type(MmCardTypes.CardType.ARTIFACT))])


## An instant costing {0}: "Target creature gets -3/-3 until end of turn."
func _wither() -> MmCardDefinition:
	return Scenario.instant("Wither", Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))],
		[Scenario.until_end_of_turn(Scenario.modify_pt(-3, -3, Scenario.targeted(0)))])


## The Hero in their main phase of Game Turn 3 with [param creatures] cast on Game Turn 1,
## holding [param hero_extras]; the Villain has a 2/2 Their Bear cast on Game Turn 2.
func _hero_main(creatures: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var bears: Array[MmCardDefinition] = [Scenario.creature("Their Bear", 2, 2)]
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(creatures, bears, hero_extras),
		creatures, bears, hero_extras, NO_CARDS, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
