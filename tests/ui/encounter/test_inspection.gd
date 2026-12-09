extends GutTest
## Which card the Inspector shows (13h, ADR 0033): the Pinned card, and while none is pinned
## the card the cursor has stayed on a moment, held a moment after the cursor leaves it.

const BEARS: int = 7
const ANGEL: int = 8


func test_nothing_is_shown_until_a_card_is_pinned() -> void:
	var inspection: Inspection = Inspection.new()

	assert_eq(inspection.shown(), Inspection.NOTHING)
	assert_eq(inspection.pinned(), Inspection.NOTHING)


func test_a_right_click_pins_a_card_and_it_is_shown() -> void:
	var inspection: Inspection = Inspection.new()

	inspection.right_click(BEARS)

	assert_eq(inspection.pinned(), BEARS)
	assert_eq(inspection.shown(), BEARS)


func test_a_second_right_click_on_it_or_one_on_nothing_lets_it_go() -> void:
	var inspection: Inspection = Inspection.new()
	inspection.right_click(BEARS)
	inspection.right_click(BEARS)
	assert_eq(inspection.shown(), Inspection.NOTHING)

	inspection.right_click(BEARS)
	inspection.right_click(Inspection.NOTHING)
	assert_eq(inspection.shown(), Inspection.NOTHING)


func test_a_right_click_on_another_card_pins_that_one() -> void:
	var inspection: Inspection = Inspection.new()
	inspection.right_click(BEARS)

	inspection.right_click(ANGEL)

	assert_eq(inspection.shown(), ANGEL)


func test_letting_go_unpins() -> void:
	var inspection: Inspection = Inspection.new()
	inspection.right_click(BEARS)

	inspection.let_go()

	assert_eq(inspection.shown(), Inspection.NOTHING)


func test_a_right_click_pins_nothing_while_something_is_dragged() -> void:
	var inspection: Inspection = Inspection.new()

	inspection.set_dragging(true)
	inspection.right_click(ANGEL)
	assert_eq(inspection.pinned(), Inspection.NOTHING, "It puts the held thing down.")

	inspection.set_dragging(false)
	inspection.right_click(ANGEL)
	assert_eq(inspection.pinned(), ANGEL)


func test_a_card_that_is_gone_is_forgotten() -> void:
	var inspection: Inspection = Inspection.new()
	inspection.right_click(BEARS)

	inspection.keep_only([BEARS, ANGEL] as Array[int])
	assert_eq(inspection.shown(), BEARS)
	inspection.keep_only([ANGEL] as Array[int])
	assert_eq(inspection.shown(), Inspection.NOTHING)


func test_a_card_the_cursor_stays_on_a_moment_is_shown_while_nothing_is_pinned() -> void:
	var inspection: Inspection = Inspection.new()

	inspection.hover(BEARS, Inspection.HOVER_DWELL_SECONDS / 2.0)
	assert_eq(inspection.shown(), Inspection.NOTHING, "The cursor may only be passing over it.")
	inspection.hover(BEARS, Inspection.HOVER_DWELL_SECONDS / 2.0)

	assert_eq(inspection.shown(), BEARS)
	assert_eq(inspection.pinned(), Inspection.NOTHING, "Hovering pins nothing.")


func test_passing_over_cards_shows_none_of_them() -> void:
	var inspection: Inspection = Inspection.new()

	inspection.hover(BEARS, Inspection.HOVER_DWELL_SECONDS / 2.0)
	inspection.hover(ANGEL, Inspection.HOVER_DWELL_SECONDS / 2.0)
	inspection.hover(Inspection.NOTHING, Inspection.HOVER_DWELL_SECONDS / 2.0)
	inspection.hover(BEARS, Inspection.HOVER_DWELL_SECONDS / 2.0)

	assert_eq(inspection.shown(), Inspection.NOTHING, "The time on a card starts again each time the cursor reaches it.")


func test_a_hovered_card_is_held_a_moment_after_the_cursor_leaves_it() -> void:
	var inspection: Inspection = Inspection.new()
	inspection.hover(BEARS, Inspection.HOVER_DWELL_SECONDS)

	inspection.hover(Inspection.NOTHING, Inspection.HOVER_HOLD_SECONDS / 2.0)
	assert_eq(inspection.shown(), BEARS)
	inspection.hover(Inspection.NOTHING, Inspection.HOVER_HOLD_SECONDS / 2.0)
	assert_eq(inspection.shown(), Inspection.NOTHING)


func test_a_hovered_card_waits_for_the_next_card_the_cursor_stays_on() -> void:
	var inspection: Inspection = Inspection.new()
	inspection.hover(BEARS, Inspection.HOVER_DWELL_SECONDS)

	inspection.hover(Inspection.NOTHING, Inspection.HOVER_HOLD_SECONDS / 2.0)
	inspection.hover(ANGEL, Inspection.HOVER_DWELL_SECONDS / 2.0)
	assert_eq(inspection.shown(), BEARS, "Crossing to the next card does not flash the sidebar.")
	inspection.hover(ANGEL, Inspection.HOVER_DWELL_SECONDS / 2.0)

	assert_eq(inspection.shown(), ANGEL)


func test_the_pinned_card_is_shown_over_a_hovered_one() -> void:
	var inspection: Inspection = Inspection.new()
	inspection.right_click(BEARS)

	inspection.hover(ANGEL, Inspection.HOVER_DWELL_SECONDS)
	assert_eq(inspection.shown(), BEARS)

	inspection.let_go()
	assert_eq(inspection.shown(), ANGEL, "The card under the cursor shows once the pin is let go.")


func test_nothing_is_hovered_while_something_is_dragged() -> void:
	var inspection: Inspection = Inspection.new()
	inspection.hover(BEARS, Inspection.HOVER_DWELL_SECONDS)

	inspection.set_dragging(true)
	inspection.hover(ANGEL, Inspection.HOVER_DWELL_SECONDS)

	assert_eq(inspection.shown(), Inspection.NOTHING)


func test_a_hovered_card_that_is_gone_is_forgotten() -> void:
	var inspection: Inspection = Inspection.new()
	inspection.hover(BEARS, Inspection.HOVER_DWELL_SECONDS)

	inspection.keep_only([ANGEL] as Array[int])

	assert_eq(inspection.shown(), Inspection.NOTHING)
