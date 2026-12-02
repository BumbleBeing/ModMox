extends GutTest
## The Villain Hand (game glossary): the Villain's hand as the Encounter Screen draws it, a
## fan of card backs hanging from the top. Like the Hand Strip it is kept across a redraw,
## so a card that lands in it makes the others ease aside rather than jump.

const SCREEN: Vector2 = Vector2(1920, 1080)

var _hand: VillainHand
var _rect: Rect2 = EncounterLayout.regions(SCREEN)["villain_hand"]
var _card: Vector2 = Vector2(EncounterLayout.VILLAIN_CARD_HEIGHT * CardGeometry.ASPECT, EncounterLayout.VILLAIN_CARD_HEIGHT)


func before_each() -> void:
	_hand = VillainHand.new()
	_hand.size = SCREEN
	add_child_autofree(_hand)


func after_each() -> void:
	# What a redraw replaced is freed at the end of the frame.
	await wait_process_frames(2)


func test_the_hand_is_that_many_card_backs_fanned_from_the_top_and_deaf_to_the_mouse() -> void:
	_hand.show_hand(5, _rect, false)

	assert_eq(_hand.count(), 5)
	var places: Array[Vector2] = EncounterLayout.villain_hand(5, _rect, _card)
	for index: int in 5:
		var back: Control = _hand.back(index)
		assert_eq(back.get_parent(), _hand)
		assert_almost_eq(back.position, places[index], Vector2(0.01, 0.01))
		assert_almost_eq(back.rotation, -EncounterLayout.fan_angle(index, 5), 0.0001)
		assert_eq(back.pivot_offset, Vector2(_card.x / 2.0, 0.0), "It turns about the middle of its top edge.")
	assert_eq(_hand.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_a_redraw_that_is_not_easing_puts_every_back_at_its_place_at_once() -> void:
	_hand.show_hand(5, _rect, false)

	_hand.show_hand(3, _rect, false)

	assert_eq(_hand.count(), 3)
	assert_eq(_hand.get_child_count(), 3)
	var three: Array[Vector2] = EncounterLayout.villain_hand(3, _rect, _card)
	for index: int in 3:
		assert_almost_eq(_hand.back(index).position, three[index], Vector2(0.01, 0.01))


func test_a_known_card_is_drawn_face_up_with_an_eye_on_the_back_at_the_right_end() -> void:
	_hand.show_hand(4, _rect, false)
	var plains: CardLook = CardLook.of_definition(load("res://content/cards/alpha/plains.tres") as MmCardDefinition)

	_hand.show_known([7], [plains])

	assert_eq(_hand.known_count(), 1)
	var face: CardFace = _hand.known_face(0)
	assert_not_null(face)
	assert_eq(face.title_text().shown_text(), "Plains")
	assert_eq(face.position, _hand.back(3).position, "Over the last back,")
	assert_eq(face.rotation, _hand.back(3).rotation, "turned as it is.")
	assert_eq(_clipping_above(face), [] as Array[Node],
		"Beside the backs, not in one: a face clipped inside a clipping back is drawn black.")
	var eyes: int = 0
	for child: Node in face.get_children():
		if child is SeenEye:
			eyes += 1
	assert_eq(eyes, 1, "The eye says the Hero sees it (game ADR 0058).")


func test_the_same_known_card_is_not_rebuilt_and_one_that_leaves_is_taken_off() -> void:
	_hand.show_hand(4, _rect, false)
	var plains: CardLook = CardLook.of_definition(load("res://content/cards/alpha/plains.tres") as MmCardDefinition)
	_hand.show_known([7], [plains])
	var face: Node = _hand.known_face(0)

	_hand.show_known([7], [plains])
	assert_eq(_hand.known_face(0), face, "Not rebuilt.")

	_hand.show_known([], [])
	assert_eq(_hand.known_count(), 0)
	assert_true(face.is_queued_for_deletion())


## The nodes above [param node] that clip their children, nearest first.
func _clipping_above(node: Node) -> Array[Node]:
	var clipping: Array[Node] = []
	var above: Node = node.get_parent()
	while above != null:
		if above is CanvasItem and (above as CanvasItem).clip_children != CanvasItem.CLIP_CHILDREN_DISABLED:
			clipping.append(above)
		above = above.get_parent()
	return clipping
