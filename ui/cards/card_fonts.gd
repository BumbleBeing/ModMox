class_name CardFonts
extends RefCounted
## The fonts cards are printed in: TeX Gyre Schola, a Century Schoolbook design under the
## GUST Font License (A234), bundled in assets/fonts/.
##
## A font asked for is kept loaded. Loading the three takes about 2 ms and loses the glyphs
## they had drawn, and nothing else holds them between one face and the next: a face made
## while no other was showing loaded all three again.

const FOLDER: String = "res://assets/fonts/tex_gyre_schola/texgyreschola-%s.otf"

## Style ("bold", "regular", "italic") → its font, kept loaded.
static var _kept: Dictionary[String, Font] = {}


## Names, type lines, P/T and chip letters.
static func title() -> Font:
	return _font("bold")


## Rules text and the artist credit.
static func body() -> Font:
	return _font("regular")


## Reminder text.
static func italic() -> Font:
	return _font("italic")


static func _font(style: String) -> Font:
	if not _kept.has(style):
		_kept[style] = load(FOLDER % style) as Font
	return _kept[style]
