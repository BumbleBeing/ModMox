extends GutTest
## The Chosen Type Chip (game ADR 0053): a permanent's chosen creature type as a chip
## holding its name, first in the chips' row of its Battlefield Face. Its words never shrink
## below a floor; on a face too small for the whole name, the name is cut with an ellipsis.

const ALPHA: String = "res://content/cards/alpha/%s.tres"


func test_a_battlefield_face_shows_its_chosen_type_first_in_its_chips_row() -> void:
	var look: CardLook = _look("ivory_tower")
	look.abilities = [FlyingAbility.new(), VigilanceAbility.new()]
	look.chosen_creature_type = "Angel"

	var face: BattlefieldFace = _battlefield(look, 240.0)

	assert_not_null(face.chosen_type_chip())
	assert_eq(face.chosen_type_chip().shown_text, "Angel")
	var drawn: Control = face.find_child("ChosenTypeChip", true, false) as Control
	assert_not_null(drawn)
	var art: Rect2 = BattlefieldFace.art_box(240.0)
	assert_almost_eq(drawn.position.x, art.position.x + KeywordChips.gap(face.chosen_type_chip().side), 0.5, "First in the row.")
	assert_eq(face.chip_letters(), ["F", "V"] as Array[String], "The keywords follow it.")


func test_a_face_with_no_chosen_type_has_no_chip_for_one() -> void:
	var face: BattlefieldFace = _battlefield(_look("ivory_tower"), 140.0)

	assert_null(face.chosen_type_chip())


func _look(file_name: String) -> CardLook:
	return CardLook.of_definition(load(ALPHA % file_name) as MmCardDefinition)


func _battlefield(look: CardLook, height: float) -> BattlefieldFace:
	var face: BattlefieldFace = BattlefieldFace.new()
	add_child_autofree(face)
	face.setup(look, height)
	return face
