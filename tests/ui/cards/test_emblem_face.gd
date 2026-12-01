extends GutTest
## An Emblem drawn in full (ADR 0033, A533, as game ADR 0112 amends it): its name, its
## Emblem Picture, the type line "Emblem" and, for a card's art, the artist's credit. It has
## no border and no rules text of its own. With no picture it shows a gray box and no credit.


func test_an_emblem_with_no_art_shows_a_gray_box_and_no_credit() -> void:
	var face: EmblemFace = _face(_look("emblems/electromancers_boon", []))

	assert_false(face.has_art())
	assert_eq(face.no_art_box().color, EmblemFace.NO_ART_COLOR)
	assert_eq(face.credit_text(), "")
	assert_eq(face.name_text(), "Electromancer's Boon")
	assert_eq(face.type_line_text(), "Emblem")


func test_an_emblem_that_borrows_a_cards_art_credits_its_artist() -> void:
	var face: EmblemFace = _face(_look("howling_mine", []))

	assert_true(face.has_art())
	assert_null(face.no_art_box())
	assert_eq(face.credit_text(), "Illus. " + ArtLibrary.shared().artist("howling_mine"))
	assert_ne(ArtLibrary.shared().artist("howling_mine"), "")


## The Inspector's Card Text is right under the face, so the face repeats none of it, and it
## stands bare on the Inspector: nothing is drawn but its name, picture, type line and credit.
func test_it_has_no_border_and_prints_no_rules_text() -> void:
	var face: EmblemFace = _face(_look("howling_mine", [0]))

	assert_eq(face.get_child_count(), 4, "Its name, its art, its type line and its credit.")
	for child: Node in face.get_children():
		assert_false(child is Panel, "No frame and no text box.")
		assert_false(child is RichTextLabel, "No rules text.")
	assert_eq(face.art().get_rect(), Rect2(0, 34, 388, 291), "The picture is as wide as the face.")


func test_it_is_scaled_from_its_design_to_the_height_it_is_given() -> void:
	var face: EmblemFace = _face(_look("", []), 738.0)

	assert_eq(face.size, EmblemFace.DESIGN * 2.0)
	assert_eq(face.no_art_box().get_rect(), Rect2(0, 68, 776, 582))


## Game ADR 0112: an Emblem granted a sprite, an Armor Icon or a Portrait, shows it where its
## art would be, a whole number of screen pixels to each of its own, with no credit.
func test_an_emblem_granted_a_sprite_shows_it_in_whole_pixels_with_no_credit() -> void:
	var icon: Texture2D = load("res://ui/sprites/armor/seers_cuirass.png")
	var look: CardLook = _look("", [])
	look.sprite = icon

	var face: EmblemFace = _face(look)

	assert_true(face.has_art())
	assert_null(face.no_art_box())
	assert_eq(face.sprite().texture, icon)
	assert_eq(face.sprite().texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_eq(face.sprite().size, Vector2(288, 288), "Nine screen pixels to each of its 32: the most that fit 291.")
	assert_eq(face.sprite().get_rect().get_center().x, 194.0, "In the middle of the picture's box.")
	assert_almost_eq(face.sprite().get_rect().get_center().y, Rect2(0, 34, 388, 291).get_center().y, 0.5)
	assert_eq(face.sprite_ground().get_rect(), Rect2(0, 34, 388, 291))
	assert_eq(face.credit_text(), "")


func test_a_sprite_keeps_to_whole_pixels_on_a_face_of_any_size() -> void:
	var look: CardLook = _look("", [])
	look.sprite = load("res://ui/sprites/armor/seers_cuirass.png")

	var face: EmblemFace = _face(look, 293.0)

	assert_eq(face.sprite().size, Vector2(224, 224), "Seven to each of its 32 in a box 231 tall, as in the Inspector.")
	assert_eq(face.sprite().position, face.sprite().position.round(), "On whole screen pixels.")


func test_an_emblem_with_neither_a_sprite_nor_art_has_no_sprite() -> void:
	var face: EmblemFace = _face(_look("", []))

	assert_null(face.sprite())
	assert_null(face.sprite_ground())


func _face(look: CardLook, height: float = 369.0) -> EmblemFace:
	var face: EmblemFace = EmblemFace.new()
	add_child_autofree(face)
	face.setup(look, height)
	return face


func _look(art_key: String, spent: Array[int]) -> CardLook:
	var definition: MmCardDefinition = load("res://content/emblems/electromancers_boon.tres")
	var seen: MmObjectView = MmObjectView.new()
	seen.name = definition.name
	seen.abilities = definition.abilities
	seen.spent_ability_indexes = spent
	return CardLook.of_held(seen, art_key, CardLook.Kind.EMBLEM)
