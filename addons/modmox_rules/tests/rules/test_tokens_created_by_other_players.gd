extends GutTest
## "[players] create(s) [token]" (CR 111.2), as "each opponent creates a 1/1 white and black
## Spirit creature token with flying" and "target opponent creates a 1/1 white Human creature
## token with lifelink": each player the Selection finds creates the tokens, so owns and
## controls them, and the player whose spell or ability it is creates none (engine ADR 0044's
## fourth addendum).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_each_opponent_creates_the_token_and_owns_and_controls_it() -> void:
	var engine: MmEngine = _hero_main([], [_free_haunting("Haunting", EachOpponentSelection.new())])

	assert_eq(Scenario.cast_and_resolve(engine, "Haunting"), "")

	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1, "The Hero creates none.")
	var spirit: MmGameObject = engine.game_state().object(tokens[0])
	assert_eq(spirit.controller_id, engine.villain().id, "CR 111.2")
	assert_eq(spirit.owner_id, engine.villain().id, "CR 111.2")


func test_target_opponent_creates_the_token() -> void:
	var opponent: TargetRequirement = Scenario.target(_opponent())
	var hunting: MmCardDefinition = Scenario.instant("Hunting", Scenario.mana_cost(0), [opponent],
		[Scenario.others_create_tokens(_human(), Scenario.targeted(0))])
	var engine: MmEngine = _hero_main([], [hunting])

	assert_eq(Scenario.cast_and_resolve(engine, "Hunting", [MmReference.to_player(engine.villain().id)]), "")

	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1)
	assert_eq(engine.game_state().object(tokens[0]).controller_id, engine.villain().id)


func test_a_dying_creatures_ability_makes_each_opponent_create_one() -> void:
	var haunted: MmCardDefinition = Scenario.creature("Haunted Bear", 2, 2,
		[Scenario.triggered(Scenario.dies(IsSourceFilter.new()), [Scenario.others_create_tokens(_spirit())])])
	var engine: MmEngine = _hero_main([haunted], [Scenario.free_destroy("Murder")])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Haunted Bear")

	assert_eq(Scenario.cast_and_resolve(engine, "Murder", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1)
	assert_eq(engine.game_state().object(tokens[0]).controller_id, engine.villain().id,
		"CR 603.3a: the ability is the Hero's, as the Bear was, so its opponent is the Villain.")


func test_the_tokens_enters_ability_is_its_creators() -> void:
	var gains: MmAbility = Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.gain_life(1, Scenario.you())])
	var spirit: MmCardDefinition = Scenario.token(1, 1, [MmCardTypes.CardColor.WHITE], ["Spirit"], [gains])
	var haunting: MmCardDefinition = Scenario.instant("Haunting", Scenario.mana_cost(0), [],
		[Scenario.others_create_tokens(spirit)])
	var engine: MmEngine = _hero_main([], [haunting])
	var hero_life: int = engine.hero().life
	var villain_life: int = engine.villain().life

	assert_eq(Scenario.cast_and_resolve(engine, "Haunting"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, villain_life + 1, "CR 603.3a: its controller's ability.")
	assert_eq(engine.hero().life, hero_life)


func test_with_no_players_given_the_abilitys_controller_creates_them_as_before() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_tokens("Kitten", Scenario.cat())])

	assert_eq(Scenario.cast_and_resolve(engine, "Kitten"), "")

	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(engine.game_state().object(tokens[0]).controller_id, engine.hero().id)


## An instant costing {0}: "[players] create a 1/1 white and black Spirit creature token with
## flying."
func _free_haunting(card_name: String, players: MmSelection) -> MmCardDefinition:
	return Scenario.instant(card_name, Scenario.mana_cost(0), [], [Scenario.others_create_tokens(_spirit(), players)])


## A 1/1 white and black Spirit creature token with flying.
func _spirit() -> MmCardDefinition:
	return Scenario.token(1, 1, [MmCardTypes.CardColor.WHITE, MmCardTypes.CardColor.BLACK], ["Spirit"],
		[FlyingAbility.new()])


## A 1/1 white Human creature token with lifelink.
func _human() -> MmCardDefinition:
	return Scenario.token(1, 1, [MmCardTypes.CardColor.WHITE], ["Human"], [LifelinkAbility.new()])


## "Opponent": a player who is not the ability's controller.
func _opponent() -> IsPlayerFilter:
	var opponent: IsPlayerFilter = IsPlayerFilter.new()
	opponent.whose = MmTrigger.Whose.OPPONENT
	return opponent


func _hero_main(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var no_permanents: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hero_extras, no_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
