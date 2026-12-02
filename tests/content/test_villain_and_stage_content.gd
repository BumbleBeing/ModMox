extends GutTest
## The authored Villains and Stages (ADR 0024, milestone 17): a Villain for each deck in
## content/decks/, and a Tier 1 Stage of each color, each Villain in at most one list of a
## Stage.

const VILLAINS: String = "res://content/villains/"
const STAGES: String = "res://content/stages/"


## Every deck in content/decks/ is a setup of exactly one Villain. A Villain's setups are its
## decks: one named after it, or one for each Tier, named <villain>_<tier>, in Tier order. A
## Villain whose Tier decks are not all written yet is invalid, so no Stage can list it.
func test_every_content_deck_is_a_setup_of_one_villain() -> void:
	var decks: Array[String] = []
	for villain: Villain in ContentStages.all_villains():
		var file: String = villain.resource_path.get_file().get_basename()
		for index: int in villain.setups.size():
			var path: String = villain.setups[index].resource_path
			var deck: String = path.get_file().get_basename()

			assert_eq(path, ContentDecks.path_of(deck), file)
			assert_true(deck == "%s_%d" % [file, index + 1] or (deck == file and villain.setups.size() == 1),
				"%s plays %s as setup %d" % [file, deck, index + 1])
			decks.append(deck)

	decks.sort()
	assert_eq(decks, ContentDecks.names())


func test_each_villain_has_a_name_a_sprite_and_at_least_one_setup() -> void:
	for villain: Villain in ContentStages.all_villains():
		var file: String = villain.resource_path.get_file().get_basename()

		assert_ne(villain.name, "", file)
		assert_eq(villain.sprite.get_size(), Vector2(32, 32), file)
		if villain.pain_sprite != null:
			assert_eq(villain.pain_sprite.get_size(), Vector2(32, 32), file)
		assert_between(villain.setups.size(), 1, Villain.TIERS, file)


func test_a_villain_with_one_setup_plays_it_at_every_tier() -> void:
	var villain: Villain = load(VILLAINS + "red_green.tres")

	for tier: int in range(1, 6):
		assert_eq(villain.setup_for_tier(tier), villain.setups[0])


func test_a_villain_with_five_setups_plays_one_for_each_tier() -> void:
	var villain: Villain = Villain.new()
	for index: int in 5:
		villain.setups.append(MmPlayerSetup.new())

	assert_eq(villain.setup_for_tier(3), villain.setups[2])
	assert_eq(villain.validate(), "")


func test_a_villain_with_another_number_of_setups_is_invalid() -> void:
	var villain: Villain = Villain.new()
	villain.setups.append(MmPlayerSetup.new())
	villain.setups.append(MmPlayerSetup.new())

	assert_ne(villain.validate(), "")


## Game ADR 0112: a Villain's own Emblems, each a title and its abilities authored in the
## Villain's file, are held at every Tier after any its setup holds, on a copy of the setup.
func test_a_villains_own_emblems_are_held_at_every_tier_after_its_setups() -> void:
	var villain: Villain = Villain.new()
	for index: int in 5:
		var setup: MmPlayerSetup = MmPlayerSetup.new()
		setup.starting_life = 20 + index
		villain.setups.append(setup)
	var decks: MmCardDefinition = _emblem("The Deck's Own")
	villain.setups[2].emblems = [decks] as Array[MmCardDefinition]
	var own: MmCardDefinition = _emblem("Lion's Roar")
	villain.emblems = [own] as Array[MmCardDefinition]

	assert_eq(villain.setup_for_tier(1).emblems, [own] as Array[MmCardDefinition])
	assert_eq(villain.setup_for_tier(3).emblems, [decks, own] as Array[MmCardDefinition])
	assert_eq(villain.setup_for_tier(3).starting_life, 22)
	assert_eq(villain.setups[2].emblems, [decks] as Array[MmCardDefinition], "The setup itself is left alone.")
	assert_eq(villain.setups[0].emblems.size(), 0)
	assert_eq(villain.validate(), "")


func test_a_villains_emblem_needs_a_title_and_an_ability() -> void:
	var villain: Villain = Villain.new()
	villain.setups.append(MmPlayerSetup.new())
	villain.emblems = [_emblem("")] as Array[MmCardDefinition]
	assert_ne(villain.validate(), "", "No title.")

	villain.emblems = [_emblem("Lion's Roar")] as Array[MmCardDefinition]
	villain.emblems[0].abilities.clear()
	assert_ne(villain.validate(), "", "No ability.")

	villain.emblems = [null] as Array[MmCardDefinition]
	assert_ne(villain.validate(), "", "No Emblem.")


func test_every_villain_in_content_is_valid() -> void:
	for villain: Villain in ContentStages.all_villains():
		assert_eq(villain.validate(), "", villain.resource_path)


func _emblem(emblem_name: String) -> MmCardDefinition:
	var emblem: MmCardDefinition = MmCardDefinition.new()
	emblem.name = emblem_name
	emblem.abilities = [FlyingAbility.new()] as Array[MmAbility]
	return emblem


## One Stage of each color at each Tier: Tier 1's since milestone 17, and Tiers 2 to 5's
## placeholders since milestone 19.
func test_there_is_one_stage_of_each_color_at_each_tier() -> void:
	for tier: int in range(1, Villain.TIERS + 1):
		var colors: Array[MmCardTypes.CardColor] = []
		for stage: StageDefinition in ContentStages.all():
			if stage.tier == tier:
				colors.append(stage.color)

		colors.sort()
		assert_eq(colors, [MmCardTypes.CardColor.WHITE, MmCardTypes.CardColor.BLUE, MmCardTypes.CardColor.BLACK,
			MmCardTypes.CardColor.RED, MmCardTypes.CardColor.GREEN] as Array[MmCardTypes.CardColor], "Tier %d" % tier)


## T10: every Stage is valid under ADR 0024. Which Villains it lists is its own: a Stage
## need not keep its color's placeholder Villain once it has Villains of its own, as Kitty
## Keep does not.
func test_each_stage_is_valid() -> void:
	for stage: StageDefinition in ContentStages.all():
		assert_eq(stage.validate(), "", stage.name)


func test_a_stage_with_a_villain_in_two_lists_is_invalid() -> void:
	var stage: StageDefinition = load(STAGES + "placeholder_green.tres").duplicate() as StageDefinition
	stage.elite_villains = stage.bosses.duplicate()

	assert_ne(stage.validate(), "")


func test_a_stage_with_no_boss_is_invalid() -> void:
	var stage: StageDefinition = load(STAGES + "placeholder_green.tres").duplicate() as StageDefinition
	stage.bosses = []

	assert_ne(stage.validate(), "")
