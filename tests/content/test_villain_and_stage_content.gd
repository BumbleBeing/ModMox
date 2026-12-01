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


## A Villain drawn with /draw-portrait has its Pain Portrait beside its Portrait, for when
## it is hurt. For testing, the placeholder Villains wear Charmed Stray's two.
func test_every_villain_has_a_pain_portrait_and_the_placeholders_are_charmed_stray() -> void:
	for file: String in ["charmed_stray", "white_black", "blue_red", "red_green"]:
		var villain: Villain = load(VILLAINS + file + ".tres")

		assert_eq(villain.sprite.resource_path, "res://ui/sprites/portraits/charmed_stray.png", file)
		assert_eq(villain.pain_sprite.resource_path, "res://ui/sprites/portraits/charmed_stray_pain.png", file)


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


## Game ADR 0112: a Villain's Emblem is drawn with the art of the Magic card of the
## Villain's name, or with its Portrait when Content holds no such art.
func test_a_villains_emblem_is_drawn_with_the_art_of_the_card_of_its_name_or_its_portrait() -> void:
	var brimaz: Villain = load(VILLAINS + "brimaz_king_of_oreskos.tres")
	var placeholder: Villain = load(VILLAINS + "white_black.tres")

	assert_eq(EmblemPicture.of_villain(brimaz).art_key, "brimaz_king_of_oreskos")
	assert_null(EmblemPicture.of_villain(brimaz).sprite)
	assert_eq(EmblemPicture.of_villain(placeholder).art_key, "", "There is no card named White-Black.")
	assert_eq(EmblemPicture.of_villain(placeholder).sprite, placeholder.sprite)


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


func test_a_stages_color_names_its_backdrop() -> void:
	var stage: StageDefinition = load(STAGES + "placeholder_green.tres")

	assert_eq(stage.backdrop(), "green")
	assert_true(Backdrops.has(stage.backdrop()))


## ADR 0038: Kitty Keep, the white Tier 1 Stage, has its Map Backdrop and Intro color; no
## other Stage has either yet.
func test_kitty_keep_has_a_map_backdrop_and_an_intro_color() -> void:
	var keep: StageDefinition = load(STAGES + "kitty_keep.tres")

	assert_eq(keep.name, "Kitty Keep")
	assert_eq(keep.color, MmCardTypes.CardColor.WHITE)
	assert_eq(keep.tier, 1)
	assert_not_null(keep.map_backdrop)
	assert_eq(Vector2i(keep.map_backdrop.get_size()), StageMapLayout.MAP_BACKDROP_SIZE)
	assert_eq(keep.map_backdrop.resource_path.get_base_dir(), "res://ui/sprites/backgrounds/stage_maps")
	assert_true(keep.has_intro_color())
	for stage: StageDefinition in ContentStages.all():
		if stage != keep:
			assert_null(stage.map_backdrop, stage.name)
			assert_false(stage.has_intro_color(), stage.name)


## ADR 0038: Kitty Keep has six Scenery Kinds, all valid: three still at 4 and three
## cats of different colors that flick their tails at 3.
func test_kitty_keep_has_six_valid_scenery_kinds() -> void:
	var keep: StageDefinition = load(STAGES + "kitty_keep.tres")
	var names: Array[String] = []
	for kind: SceneryKind in keep.scenery:
		assert_eq(kind.validate(), "", kind.name)
		names.append(kind.name)
		var is_creature: bool = kind.frames.size() > 1
		assert_eq(kind.scale, 3 if is_creature else 4, kind.name)

	assert_eq(names, ["Tree", "Flower Bush", "Hay Bale", "Ginger Cat", "Gray Cat", "Black Cat"] as Array[String])
	assert_not_null(keep.scenery_ground, "Its Scenery keeps off the castle and the sky.")
	assert_eq(Vector2i(keep.scenery_ground.get_size()), StageMapLayout.MAP_BACKDROP_SIZE)


## Kitty Keep's trees stand thick, most of them in groves.
func test_kitty_keeps_trees_stand_thick_and_in_groves() -> void:
	var tree: SceneryKind = (load(STAGES + "kitty_keep.tres") as StageDefinition).scenery[0]

	assert_eq([tree.least, tree.most], [12, 21], "three times the 4 to 7 it began with")
	assert_eq(tree.clustering, 0.75)


## ADR 0038: each Stage says where the light its Scenery Shadows are cast by comes from,
## the lower left of the screen unless it says otherwise, as Kitty Keep's does: 220, a little
## nearer the left than the default.
func test_a_stages_light_comes_from_the_lower_left_unless_it_says_otherwise() -> void:
	assert_eq(StageDefinition.new().light_angle, 225.0)
	assert_eq((load(STAGES + "kitty_keep.tres") as StageDefinition).light_angle, 220.0)


## ADR 0038: Kitty Keep's Scenery Ground is clear all along its path, so no Scenery stands on it.
func test_kitty_keeps_scenery_keeps_off_its_path() -> void:
	var keep: StageDefinition = load(STAGES + "kitty_keep.tres")
	var picture: Image = keep.map_backdrop.get_image()
	# The path's fill and its darker edge.
	var path: Array[Color] = [Color8(226, 206, 160), Color8(198, 176, 128)]
	var on_path: int = 0
	var path_ground: int = 0
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			if path.has(picture.get_pixel(x, y)):
				on_path += 1
				path_ground += 1 if keep.scenery_ground.get_pixel(x, y).a >= 0.5 else 0

	assert_gt(on_path, 5000, "the path is found")
	assert_eq(path_ground, 0, "none of the path is ground")
