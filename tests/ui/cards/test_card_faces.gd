extends GutTest
## A Card Face draws a card in full; a Battlefield Face draws a permanent with its border,
## name, art, P/T box and keyword chips, turned sideways and darkened when tapped.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const ALPHA: String = "res://content/cards/alpha/%s.tres"


func test_an_untapped_battlefield_face_is_upright_and_not_darkened() -> void:
	var face: BattlefieldFace = _battlefield(_look("grizzly_bears"), 140.0)

	assert_eq(face.custom_minimum_size, BattlefieldFace.size_for(140.0))
	assert_eq(face.card().rotation_degrees, 0.0)
	assert_false(face.is_darkened())
	assert_null(face.tap_symbol())


func test_a_permanent_is_dimmed_while_a_permission_of_it_is_spent_this_turn() -> void:
	var seen: MmObjectView = MmObjectView.new()
	seen.name = "Assemble the Players"

	assert_false(CardLook.of_view(seen).is_dimmed)
	seen.permissions_used_this_turn = {1: "Savannah Lions"}
	assert_true(CardLook.of_view(seen).is_dimmed)


func test_a_permanent_is_dimmed_while_a_trigger_of_it_is_spent_this_turn() -> void:
	var seen: MmObjectView = MmObjectView.new()
	seen.name = "Tocasia's Welcome"

	assert_false(CardLook.of_view(seen).is_dimmed)
	seen.triggered_this_turn = [0]
	assert_true(CardLook.of_view(seen).is_dimmed)


func test_a_tapped_battlefield_face_turns_sideways_darkens_and_keeps_its_tap_symbol_upright() -> void:
	var look: CardLook = _look("grizzly_bears")
	look.is_tapped = true

	var face: BattlefieldFace = _battlefield(look, 140.0)

	var upright: Vector2 = BattlefieldFace.size_for(140.0)
	assert_eq(face.custom_minimum_size, Vector2(upright.y, upright.x), "It takes up its sideways footprint.")
	assert_eq(face.card().rotation_degrees, 90.0)
	assert_true(face.is_darkened())
	assert_almost_eq(face.tap_symbol().get_global_transform().get_rotation(), 0.0, 0.0001)
	assert_eq(face.tap_symbol().modulate.a, 0.5)


func test_an_attached_face_lies_sideways_without_being_darkened_and_carries_the_attached_mark() -> void:
	var face: BattlefieldFace = _attached(_look("ivory_tower"), 140.0)

	var upright: Vector2 = BattlefieldFace.size_for(140.0)
	assert_true(face.is_attached())
	assert_eq(face.custom_minimum_size, Vector2(upright.y, upright.x), "Its sideways footprint.")
	assert_eq(face.card().rotation_degrees, 90.0, "Its name runs down its right side.")
	assert_false(face.is_darkened(), "Sideways is not tapped here.")
	assert_null(face.tap_symbol(), "Its art is behind the permanent it is attached to.")
	var mark: AttachedMark = face.attached_mark()
	assert_not_null(mark)
	var strip: float = BattlefieldFace.attached_strip(140.0)
	assert_eq(Rect2(mark.position, mark.size), Rect2(upright.x - strip, 0.0, strip, strip),
		"A square as wide as the strip that shows, in the corner past the end of its name.")
	assert_null(_battlefield(_look("ivory_tower"), 140.0).attached_mark(), "A face on its own has none.")
	assert_almost_eq(face.name_text().position.x + face.name_text().size.x, mark.position.x, 0.01, "Its name stops short of the mark.")


func test_a_tapped_attached_face_is_darkened_like_any_tapped_permanent_and_eases_there() -> void:
	var look: CardLook = _look("ivory_tower")
	look.is_tapped = true

	var face: BattlefieldFace = _attached(look, 140.0)

	assert_eq(face.card().rotation_degrees, 90.0)
	assert_true(face.is_darkened())
	assert_almost_eq(face.shade_alpha(), BattlefieldFace.TAPPED_SHADE, 0.0001)
	assert_null(face.tap_symbol())
	face.show_turn(0.5)
	assert_eq(face.card().rotation_degrees, 90.0, "It stays sideways while it untaps;")
	assert_almost_eq(face.shade_alpha(), BattlefieldFace.TAPPED_SHADE / 2.0, 0.0001, "only the shade eases.")
	face.show_turn(0.0)
	assert_false(face.is_darkened())
	assert_eq(face.card().rotation_degrees, 90.0)


func test_a_summoning_sick_creature_is_darkened_a_little_with_the_spiral_over_the_middle_of_its_art() -> void:
	var look: CardLook = _look("grizzly_bears")
	look.is_summoning_sick = true

	var face: BattlefieldFace = _battlefield(look, 140.0)

	var spiral: SicknessSpiral = face.sickness_spiral()
	var art: Rect2 = BattlefieldFace.art_box(140.0)
	assert_almost_eq(face.darkness(), BattlefieldFace.SICK_SHADE, 0.0001)
	assert_lt(BattlefieldFace.SICK_SHADE, BattlefieldFace.TAPPED_SHADE, "Less than a tapped one.")
	assert_false(face.is_darkened(), "Not as a tapped one is.")
	assert_null(face.tap_symbol())
	assert_not_null(spiral)
	assert_eq(spiral.get_parent(), face.card(), "It moves with the card.")
	assert_eq(spiral.get_index(), face.card().get_child_count() - 1, "Over everything on the face.")
	assert_almost_eq(spiral.position + spiral.size / 2.0, art.get_center(), Vector2(0.5, 0.5))
	assert_eq(spiral.size.x, SicknessSpiral.side_in(art.size))


func test_a_creature_that_is_not_summoning_sick_and_a_sick_noncreature_show_nothing_of_it() -> void:
	var land: CardLook = _look("forest")
	land.is_summoning_sick = true

	for face: BattlefieldFace in [_battlefield(_look("grizzly_bears"), 140.0), _battlefield(land, 140.0)]:
		assert_null(face.sickness_spiral())
		assert_eq(face.darkness(), 0.0)


func test_a_look_takes_its_summoning_sickness_from_the_view_and_has_none_as_printed() -> void:
	var seen: MmObjectView = MmObjectView.new()
	seen.name = "Grizzly Bears"

	assert_false(CardLook.of_view(seen).is_summoning_sick)
	seen.is_summoning_sick = true
	assert_true(CardLook.of_view(seen).is_summoning_sick)
	assert_true(CardLook.of_view(seen).copy().is_summoning_sick)
	assert_false(_look("grizzly_bears").is_summoning_sick)


func test_a_damaged_creature_shows_its_damage_on_a_chip_over_its_toughness() -> void:
	var look: CardLook = _look("grizzly_bears")
	look.damage_marked = 2

	var face: BattlefieldFace = _battlefield(look, 140.0)

	var box: Rect2 = BattlefieldFace.power_toughness_box(140.0)
	var chip: DamageChip = face.damage_chip()
	assert_eq(chip.amount, 2)
	assert_almost_eq(chip.position, DamageChip.box_over(box).position, Vector2(0.001, 0.001))
	assert_almost_eq(chip.size, DamageChip.box_over(box).size, Vector2(0.001, 0.001))
	assert_eq(chip.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(chip.get_parent(), face.card(), "It turns with the card when the creature is tapped.")
	assert_eq(chip.get_index(), face.card().get_child_count() - 1, "And is drawn over everything else on it.")


func test_a_creature_with_no_damage_and_a_damaged_noncreature_have_no_chip() -> void:
	var land: CardLook = _look("forest")
	land.damage_marked = 3

	assert_null(_battlefield(_look("grizzly_bears"), 140.0).damage_chip())
	assert_null(_battlefield(land, 140.0).damage_chip())


func test_damage_does_not_change_the_power_and_toughness_shown() -> void:
	var look: CardLook = _look("grizzly_bears")
	var texts: Array[String] = look.power_toughness_texts()
	var colors: Array[Color] = look.power_toughness_colors()

	look.damage_marked = 1

	assert_eq(look.power_toughness_texts(), texts)
	assert_eq(look.power_toughness_colors(), colors)


func test_a_look_takes_its_damage_from_the_view_and_has_none_as_printed() -> void:
	var view: MmObjectView = MmObjectView.new()
	view.damage_marked = 3

	assert_eq(CardLook.of_view(view).damage_marked, 3)
	assert_eq(_look("grizzly_bears").damage_marked, 0)


func test_a_permanent_with_counters_shows_them_on_a_chip_in_its_arts_top_left_corner() -> void:
	var look: CardLook = _look("grizzly_bears")
	look.counters = {MmCounter.Kind.PLUS_ONE_PLUS_ONE: 2}
	look.damage_marked = 1

	var face: BattlefieldFace = _battlefield(look, 140.0)

	var place: Rect2 = CounterChip.box_in(BattlefieldFace.art_box(140.0), BattlefieldFace.power_toughness_box(140.0))
	var chip: CounterChip = face.counter_chip()
	assert_eq([chip.kind, chip.amount], [MmCounter.Kind.PLUS_ONE_PLUS_ONE, 2])
	assert_almost_eq(chip.position, place.position, Vector2(0.001, 0.001))
	assert_almost_eq(chip.size, place.size, Vector2(0.001, 0.001))
	assert_eq(chip.get_parent(), face.card(), "It turns with the card when the permanent is tapped.")
	assert_eq(face.damage_chip().get_index(), chip.get_index() + 1, "Just under the Damage Chip, over everything else.")
	assert_false(Rect2(chip.position, chip.size).intersects(Rect2(face.damage_chip().position, face.damage_chip().size)))


func test_minus_counters_show_as_their_own_kind_and_a_noncreature_shows_counters_too() -> void:
	var bears: CardLook = _look("grizzly_bears")
	bears.counters = {MmCounter.Kind.MINUS_ONE_MINUS_ONE: 1}
	var land: CardLook = _look("forest")
	land.counters = {MmCounter.Kind.PLUS_ONE_PLUS_ONE: 3}

	var chip: CounterChip = _battlefield(bears, 140.0).counter_chip()

	assert_eq([chip.kind, chip.amount], [MmCounter.Kind.MINUS_ONE_MINUS_ONE, 1])
	assert_eq(_battlefield(land, 140.0).counter_chip().amount, 3)


func test_a_permanent_with_no_counters_has_no_counter_chip() -> void:
	var emptied: CardLook = _look("grizzly_bears")
	emptied.counters = {MmCounter.Kind.PLUS_ONE_PLUS_ONE: 0}

	assert_null(_battlefield(_look("grizzly_bears"), 140.0).counter_chip())
	assert_null(_battlefield(emptied, 140.0).counter_chip())


func test_stun_counters_show_as_stun_stars_over_the_art_not_on_a_counter_chip() -> void:
	var look: CardLook = _look("grizzly_bears")
	look.counters = {MmCounter.Kind.STUN: 3}

	var face: BattlefieldFace = _battlefield(look, 140.0)

	var stars: StunStars = face.stun_stars()
	assert_null(face.counter_chip(), "Game ADR 0108: a stun counter has no Counter Chip.")
	assert_not_null(stars)
	assert_eq(stars.count, 3, "One star for each counter.")
	assert_eq(stars.get_parent(), face.card(), "It moves with the card.")
	assert_eq(Rect2(stars.position, stars.size), BattlefieldFace.art_box(140.0))
	assert_null(_battlefield(_look("grizzly_bears"), 140.0).stun_stars())


func test_a_stunned_permanent_with_plus_counters_shows_both() -> void:
	var land: CardLook = _look("forest")
	land.counters = {MmCounter.Kind.PLUS_ONE_PLUS_ONE: 2, MmCounter.Kind.STUN: 1}

	var face: BattlefieldFace = _battlefield(land, 140.0)

	assert_eq([face.counter_chip().kind, face.counter_chip().amount], [MmCounter.Kind.PLUS_ONE_PLUS_ONE, 2])
	assert_eq(face.stun_stars().count, 1, "A noncreature shows them too.")


func test_a_look_takes_its_counters_from_the_view_and_has_none_as_printed() -> void:
	var view: MmObjectView = MmObjectView.new()
	view.counters = {MmCounter.Kind.MINUS_ONE_MINUS_ONE: 2}

	var look: CardLook = CardLook.of_view(view)
	view.counters[MmCounter.Kind.MINUS_ONE_MINUS_ONE] = 5

	assert_eq(look.counters, {MmCounter.Kind.MINUS_ONE_MINUS_ONE: 2}, "Its own copy.")
	assert_eq(_look("grizzly_bears").counters.size(), 0)


func test_a_battlefield_face_shows_its_keyword_chips() -> void:
	var face: BattlefieldFace = _battlefield(_look("serra_angel"), 140.0)

	assert_eq(face.chip_letters(), ["F", "V"] as Array[String])


func test_a_card_without_art_shows_its_name_in_the_art_window() -> void:
	var look: CardLook = _look("grizzly_bears")
	look.art_key = "no_such_card"

	var face: CardFace = _card(look, 400.0)

	assert_null(face.art())
	assert_eq(face.art_fallback_text().shown_text(), "Grizzly Bears")
	assert_null(face.artist_text())


func test_a_type_line_of_every_creature_type_says_all_in_its_own_color() -> void:
	# ADR 0075: changeling's creature types are "(All)", not every one of them listed.
	var look: CardLook = _look("grizzly_bears")
	look.is_every_creature_type = true

	var face: CardFace = _card(look, 400.0)

	assert_eq(look.type_line(), "Creature — (All)", "Bear is a creature type, so it is part of the All.")
	assert_eq(face.type_line_text().shown_text(), "Creature — (All)")
	assert_eq(face.type_line_text().run_colors(), [Color.BLACK, CardLook.EVERY_CREATURE_TYPE_COLOR] as Array[Color])
	assert_ne(CardLook.EVERY_CREATURE_TYPE_COLOR, Color.BLACK)


func test_a_type_line_of_every_creature_type_keeps_its_other_subtypes() -> void:
	var look: CardLook = _look("grizzly_bears")
	look.card_types = [MmCardTypes.CardType.ARTIFACT, MmCardTypes.CardType.CREATURE]
	look.subtypes = ["Equipment", "Shapeshifter"]
	look.is_every_creature_type = true

	assert_eq(look.type_line(), "Artifact Creature — Equipment (All)")


func test_a_look_is_every_creature_type_as_printed_and_as_viewed() -> void:
	var view: MmObjectView = MmObjectView.new()
	view.is_every_creature_type = true

	assert_true(CardLook.of_characteristics(MmCharacteristics.printed(Scenario.changeling())).is_every_creature_type)
	assert_true(CardLook.of_view(view).is_every_creature_type)
	assert_false(_look("grizzly_bears").is_every_creature_type)


func _look(file_name: String) -> CardLook:
	return CardLook.of_definition(load(ALPHA % file_name) as MmCardDefinition)


func _card(look: CardLook, height: float) -> CardFace:
	var face: CardFace = CardFace.new()
	add_child_autofree(face)
	face.setup(look, height)
	return face


func _battlefield(look: CardLook, height: float) -> BattlefieldFace:
	var face: BattlefieldFace = BattlefieldFace.new()
	add_child_autofree(face)
	face.setup(look, height)
	return face


func _attached(look: CardLook, height: float) -> BattlefieldFace:
	var face: BattlefieldFace = BattlefieldFace.new()
	add_child_autofree(face)
	face.setup(look, height, true)
	return face
