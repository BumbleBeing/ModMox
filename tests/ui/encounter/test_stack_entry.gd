extends GutTest
## A Stack Window entry: two cut lines, its color on its border and stripe, the Glow's
## color on its border while it can be chosen, and move buttons while it is being ordered.

const COLOR: Color = Color("#9a86c9")


func test_an_entry_has_no_grip_until_it_is_given_one() -> void:
	var entry: StackEntry = StackEntry.new("", "You gain 1 life.", "Hero", StackColors.PLAIN, true)
	add_child_autofree(entry)
	assert_null(entry.grip())
	assert_ne(entry.mouse_default_cursor_shape, Control.CURSOR_VSIZE)

	entry.add_grip()

	assert_not_null(entry.grip())
	assert_eq(entry.grip().custom_minimum_size.x, StackEntry.GRIP_WIDTH)
	assert_eq(entry.grip().mouse_filter, Control.MOUSE_FILTER_IGNORE, "A press on the grip is a press on the entry.")
	assert_eq(entry.mouse_default_cursor_shape, Control.CURSOR_VSIZE, "The cursor says it moves up and down.")
