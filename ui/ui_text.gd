class_name UiText
extends RefCounted
## The interface's own text, set in Linux Libertine (the project's default font; cards keep
## CardFonts). Libertine reads smaller than the font the sizes were first chosen for, so a
## helper that is handed a size raises it by RAISE.

## How many points a size chosen for the old font is raised by.
const RAISE: int = 2
## How a label that wraps its words breaks a line (AUTOWRAP_WORD_SMART): between words, and
## inside a word too long for a line of its own.
const WRAP: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE


## The bold face, for a line that must stand out, such as the opening-hand overlay's heading.
static func bold() -> Font:
	return load("res://assets/fonts/linux_libertine/linlibertine-bold.ttf") as Font


## How many lines [param text] takes in [param font] at [param font_size], wrapped at
## [param width] as a label that wraps its words wraps it.
static func line_count(text: String, font: Font, width: float, font_size: int) -> int:
	if text == "":
		return 0
	var height: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, -1, WRAP).y
	return roundi(height / font.get_height(font_size))


## The largest font size from [param largest] down to [param smallest] at which [param text],
## in [param font] and wrapped at [param box]'s width, is no taller than [param box], its
## lines [param line_gap] apart; [param smallest] when none is. The sizes are those drawn,
## already raised by RAISE.
static func fitting_size(text: String, font: Font, box: Vector2, largest: int, smallest: int,
		line_gap: float = 0.0) -> int:
	var font_size: int = largest
	while font_size > smallest \
			and line_count(text, font, box.x, font_size) * (font.get_height(font_size) + line_gap) - line_gap > box.y:
		font_size -= 1
	return font_size


## The largest font size from [param largest] down to [param smallest] at which [param text]
## in [param font] fits on one line [param width] wide; [param smallest] when none does.
static func fitting_line_size(text: String, font: Font, width: float, largest: int, smallest: int) -> int:
	var font_size: int = largest
	while font_size > smallest and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	return font_size


## Keeps the text of [param label], its font size already set, inside [param box], which
## becomes its size: its words wrap, its font shrinks until every line fits, no smaller than
## [param smallest], and what still does not fit at that size is cut with an ellipsis. The
## box is given, since a label that did not wrap has already grown to its text. Call it in
## the tree, where the label has the game's font.
static func fit_label(label: Label, box: Vector2, smallest: int) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size = box
	var largest: int = label.get_theme_font_size("font_size")
	label.add_theme_font_size_override("font_size", fitting_size(label.text, label.get_theme_font("font"), box,
		largest, mini(smallest, largest), label.get_theme_constant("line_spacing")))
