extends GutTest
## TokenArt (game ADR 0045): which tokens a card makes, and which of its first printing's
## related parts is the token whose art they use.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CAT: String = "res://content/tokens/cat_1_1_white.tres"
const CAT_BEAST: String = "res://content/tokens/cat_beast_2_2_white.tres"
const MONSTER_ROLE: String = "res://content/tokens/monster_role.tres"
const SORCERER_ROLE: String = "res://content/tokens/sorcerer_role.tres"
## Scryfall's flip token with the Monster Role above and the Sorcerer Role below, as much of
## it as TokenArt reads.
const MONSTER_SORCERER: Dictionary = {"name": "Monster // Sorcerer", "layout": "flip",
	"card_faces": [{"name": "Monster"}, {"name": "Sorcerer"}],
	"image_uris": {"art_crop": "art crop", "png": "whole card"}}
const WICKED_ROLE: String = "res://content/tokens/wicked_role.tres"
const CURSED_ROLE: String = "res://content/tokens/cursed_role.tres"
## Scryfall's flip token with the Wicked Role above and the Cursed Role below, as much of it
## as TokenArt reads: Wilds of Eldraine's, which printed each face with the other's picture.
const WICKED_CURSED: Dictionary = {"id": "a9b7040e-cd24-42cc-b043-9af8c557da6a", "name": "Wicked // Cursed",
	"layout": "flip", "card_faces": [{"name": "Wicked"}, {"name": "Cursed"}],
	"image_uris": {"art_crop": "art crop", "png": "whole card"}}


func test_a_card_makes_each_token_its_abilities_create_once() -> void:
	var cat: MmCardDefinition = load(CAT) as MmCardDefinition
	var parent: MmCardDefinition = Scenario.creature("Parent", 2, 2, [
		Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.create_tokens(cat)]),
		Scenario.triggered(Scenario.dies(IsSourceFilter.new()), [Scenario.create_tokens(cat, 2)])])

	assert_eq(TokenArt.tokens_made_by(parent), [cat] as Array[MmCardDefinition])
	assert_eq(TokenArt.key_of(cat), "tokens/cat_1_1_white")


func test_a_card_makes_the_tokens_its_modes_create() -> void:
	var cat_beast: MmCardDefinition = load(CAT_BEAST) as MmCardDefinition
	var retreat: MmCardDefinition = Scenario.enchantment("Retreat", [Scenario.modal_triggered(
		Scenario.enters(Scenario.of_type(MmCardTypes.CardType.LAND), MmTrigger.Whose.YOU), [
			Scenario.ability_mode([], [Scenario.create_tokens(cat_beast)]),
			Scenario.ability_mode([], [Scenario.gain_life(1, Scenario.you())]),
		])])

	assert_eq(TokenArt.tokens_made_by(retreat), [cat_beast] as Array[MmCardDefinition], "ADR 0046: a mode's effects count too.")
	assert_eq(TokenArt.key_of(cat_beast), "tokens/cat_beast_2_2_white")


func test_a_card_makes_the_tokens_an_effect_it_may_pay_for_creates() -> void:
	# Myrsmith's: "you may pay {1}. If you do, create ...", and an "if" around a "you may".
	var cat: MmCardDefinition = load(CAT) as MmCardDefinition
	var cat_beast: MmCardDefinition = load(CAT_BEAST) as MmCardDefinition
	var paying: MayPayEffect = Scenario.may_pay_mana(Scenario.mana_cost(1), Scenario.create_tokens(cat))
	var maybe: IfEffect = Scenario.if_then(LifeAtLeastStartingCondition.new(), Scenario.may(Scenario.create_tokens(cat_beast)))
	var smith: MmCardDefinition = Scenario.creature("Smith", 2, 1, [
		Scenario.triggered(Scenario.casts(Scenario.of_type(MmCardTypes.CardType.ARTIFACT), MmTrigger.Whose.YOU), [paying, maybe])])

	assert_eq(TokenArt.tokens_made_by(smith), [cat, cat_beast] as Array[MmCardDefinition])


func test_a_card_makes_the_tokens_its_adventure_creates() -> void:
	# Conceited Witch's Price of Beauty creates its Wicked Role (engine ADR 0078).
	var cat: MmCardDefinition = load(CAT) as MmCardDefinition
	var guide: MmCardDefinition = Scenario.adventurer()
	var make: SpellAbility = SpellAbility.new()
	make.effects = [Scenario.create_tokens(cat)]
	guide.adventure.abilities = [make]

	assert_eq(TokenArt.tokens_made_by(guide), [cat] as Array[MmCardDefinition])


func test_a_token_made_in_code_has_no_file_and_no_art() -> void:
	var spell: MmCardDefinition = Scenario.free_tokens("Kitten", Scenario.cat())

	assert_eq(TokenArt.tokens_made_by(spell).size(), 0)


func test_the_token_part_is_found_by_its_name_without_the_word_token() -> void:
	var printing: Dictionary = {"all_parts": [
		{"component": "combo_piece", "name": "Prideful Parent", "uri": "card"},
		{"component": "token", "name": "Cat Warrior", "uri": "warrior"},
		{"component": "token", "name": "Cat", "uri": "cat"},
	]}

	assert_eq(TokenArt.part_for(printing, load(CAT) as MmCardDefinition).get("uri", ""), "cat")
	assert_eq(TokenArt.part_for({}, load(CAT) as MmCardDefinition), {})


func test_a_role_token_part_is_found_by_its_face_named_without_the_word_role() -> void:
	# Scryfall prints the Wicked Role as one face of a flip token, "Wicked // Cursed".
	var printing: Dictionary = {"all_parts": [
		{"component": "combo_piece", "name": "Conceited Witch // Price of Beauty", "uri": "card"},
		{"component": "token", "name": "Wicked // Cursed", "uri": "roles"},
	]}
	var wicked: MmCardDefinition = load("res://content/tokens/wicked_role.tres") as MmCardDefinition
	var monster: MmCardDefinition = MmCardDefinition.new()
	monster.name = "Monster Role"
	monster.subtypes = ["Aura", "Role"]

	assert_eq(TokenArt.part_for(printing, wicked).get("uri", ""), "roles")
	assert_eq(TokenArt.part_for(printing, monster), {}, "No face is a Monster.")
	assert_eq(TokenArt.part_for({"all_parts": [{"component": "token", "name": "Wicked Role", "uri": "one"}]}, wicked)
		.get("uri", ""), "one", "A Role printed alone, under its whole name.")


func test_a_flip_tokens_art_is_cut_to_the_art_panel_of_its_upper_face() -> void:
	# Scryfall's art crop of a flip token is its whole upper face, rules text and all; its
	# picture is the panel at its left, below the type line.
	var face: Image = Image.create(684, 570, false, Image.FORMAT_RGB8)
	face.fill(Color.WHITE)
	face.fill_rect(Rect2i(0, 66, 237, 305), Color.RED)

	var panel: Image = TokenArt.art_of({"layout": "flip"}, face)

	assert_eq(panel.get_size(), Vector2i(237, 305))
	assert_eq(panel.get_pixel(0, 0), Color.RED)
	assert_eq(panel.get_pixel(236, 304), Color.RED)
	assert_eq(TokenArt.art_of({"layout": "token"}, face), face, "Any other token's art crop is its art.")


func test_a_token_no_card_makes_is_searched_for_by_its_own_name() -> void:
	# The Sorcerer Role, which only Seer's Greaves' Emblem makes.
	assert_eq(TokenArt.search_query(load(SORCERER_ROLE) as MmCardDefinition), "t:token name:\"Sorcerer\"",
		"A Role by the name of its face.")
	assert_eq(TokenArt.search_query(load(CAT) as MmCardDefinition), "t:token name:\"Cat\"")


func test_of_the_tokens_found_only_those_named_as_it_is_are_kept() -> void:
	var found: Array = [
		{"name": "Sorcerer's Familiar", "layout": "token"},
		MONSTER_SORCERER,
		{"name": "Wicked // Cursed", "layout": "flip"},
	]

	assert_eq(TokenArt.named_as(found, load(SORCERER_ROLE) as MmCardDefinition), [MONSTER_SORCERER])
	assert_eq(TokenArt.named_as(found, load(CAT) as MmCardDefinition), [])


func test_a_role_below_on_a_flip_token_is_its_lower_face_and_its_art_is_on_the_whole_card() -> void:
	var sorcerer: MmCardDefinition = load(SORCERER_ROLE) as MmCardDefinition
	var monster: MmCardDefinition = load(MONSTER_ROLE) as MmCardDefinition

	assert_true(TokenArt.is_lower_face(MONSTER_SORCERER, sorcerer))
	assert_false(TokenArt.is_lower_face(MONSTER_SORCERER, monster))
	assert_false(TokenArt.is_lower_face({"name": "Cat", "layout": "token"}, load(CAT) as MmCardDefinition))
	assert_eq(TokenArt.image_url(MONSTER_SORCERER, sorcerer), "whole card", "Its art crop holds only the upper face.")
	assert_eq(TokenArt.image_url(MONSTER_SORCERER, monster), "art crop")
	assert_true(TokenArt.takes_lower_picture(MONSTER_SORCERER, sorcerer), "Each face's own picture.")
	assert_false(TokenArt.takes_lower_picture(MONSTER_SORCERER, monster))


func test_a_role_on_a_printing_that_swapped_the_pictures_takes_the_other_faces_picture() -> void:
	# Wicked // Cursed prints the toad under a curse on the Wicked face and the witch at her
	# cauldron on the Cursed face, by accident (engine ADR 0044's addendum).
	var wicked: MmCardDefinition = load(WICKED_ROLE) as MmCardDefinition
	var cursed: MmCardDefinition = load(CURSED_ROLE) as MmCardDefinition

	assert_true(TokenArt.is_lower_face(WICKED_CURSED, cursed), "Its name is still printed below.")
	assert_true(TokenArt.takes_lower_picture(WICKED_CURSED, wicked))
	assert_false(TokenArt.takes_lower_picture(WICKED_CURSED, cursed))
	assert_eq(TokenArt.image_url(WICKED_CURSED, wicked), "whole card", "The lower face's picture is on the whole card.")
	assert_eq(TokenArt.image_url(WICKED_CURSED, cursed), "art crop")


func test_another_printing_of_the_same_flip_token_keeps_each_faces_own_picture() -> void:
	var printing: Dictionary = WICKED_CURSED.duplicate(true)
	printing["id"] = "another printing"
	var wicked: MmCardDefinition = load(WICKED_ROLE) as MmCardDefinition
	var cursed: MmCardDefinition = load(CURSED_ROLE) as MmCardDefinition

	assert_false(TokenArt.takes_lower_picture(printing, wicked))
	assert_true(TokenArt.takes_lower_picture(printing, cursed))
	assert_eq(TokenArt.image_url(printing, cursed), "whole card")


func test_a_lower_faces_art_is_cut_from_the_whole_card_turned_upside_down() -> void:
	# The lower face reads upright once the card is turned, its art panel where the upper
	# face's is but 5 pixels left and 32 down, as Monster // Sorcerer (744 × 1040) is printed.
	var card: Image = Image.create(744, 1040, false, Image.FORMAT_RGB8)
	card.fill(Color.WHITE)
	card.fill_rect(Rect2i(482, 517, 237, 305), Color.RED)
	card.set_pixel(718, 821, Color.BLUE)  # The panel's top left corner, once turned.

	var panel: Image = TokenArt.lower_face_art_of(card)

	assert_eq(panel.get_size(), Vector2i(237, 305))
	assert_eq(panel.get_pixel(0, 0), Color.BLUE)
	assert_eq(panel.get_pixel(1, 0), Color.RED)
	assert_eq(panel.get_pixel(236, 304), Color.RED)

