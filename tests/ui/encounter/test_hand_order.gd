extends GutTest
## The Hand Order: the order the Hero keeps their hand in, by Card Identity (A374, A379).

var _order: HandOrder


func before_each() -> void:
	_order = HandOrder.new()


func test_cards_first_stand_in_the_order_they_are_handed_in() -> void:
	_order.update([5, 3, 9] as Array[int], false)

	assert_eq(_order.cards(), [5, 3, 9] as Array[int])
	assert_eq(_order.place_of(3), 1)
	assert_eq(_order.place_of(4), -1)


func test_a_new_card_joins_at_the_right_end_wherever_the_engine_lists_it() -> void:
	_order.update([5, 3, 9] as Array[int], false)

	_order.update([4, 5, 3, 9] as Array[int], false)

	assert_eq(_order.cards(), [5, 3, 9, 4] as Array[int])


func test_a_lone_card_can_be_put_down_again() -> void:
	_order.update([5] as Array[int], false)

	_order.place(5, 0)

	assert_eq(_order.cards(), [5] as Array[int])


func test_a_card_that_is_not_in_hand_cannot_be_placed() -> void:
	_order.update([5, 3] as Array[int], false)

	_order.place(8, 0)

	assert_eq(_order.cards(), [5, 3] as Array[int])


func test_a_card_that_leaves_is_no_longer_listed() -> void:
	_order.update([5, 3, 9] as Array[int], false)

	_order.update([5, 9] as Array[int], false)

	assert_eq(_order.cards(), [5, 9] as Array[int])
	assert_eq(_order.place_of(3), -1)


func test_a_card_cannot_be_placed_while_it_is_away() -> void:
	_order.update([5, 3, 9] as Array[int], false)
	_order.update([5, 9] as Array[int], false)

	_order.place(3, 0)
	_order.update([5, 9, 3] as Array[int], true)

	assert_eq(_order.cards(), [5, 3, 9] as Array[int])
