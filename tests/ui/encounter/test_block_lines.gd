extends GutTest
## BlockLines draws a line from each blocker to its attacker.


func test_it_covers_the_screen_and_never_takes_the_mouse() -> void:
	var lines: BlockLines = BlockLines.new()
	add_child_autofree(lines)

	assert_eq(lines.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(lines.anchor_right, 1.0)
	assert_eq(lines.anchor_bottom, 1.0)


func test_it_draws_without_error_even_a_line_of_no_length() -> void:
	var lines: BlockLines = BlockLines.new()
	add_child_autofree(lines)

	lines.show_lines([
		_line(Vector2(100, 500), Vector2(140, 440), true),
		_line(Vector2(50, 50), Vector2(50, 50), false),
	])
	await wait_process_frames(2)

	assert_eq(lines.line_count(), 2)


func _line(from: Vector2, to: Vector2, is_chosen: bool) -> BlockLines.Line:
	return BlockLines.Line.new(from, to, is_chosen)
