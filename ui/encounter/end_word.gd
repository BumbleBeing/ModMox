class_name EndWord
extends Control
## Victory or Defeat, the word the end-of-encounter banner says, in the Logo's blocky letters
## at a whole multiple of their size. Each letter is its own 32 × 32 sprite, its shadow drawn
## in it, set where SETTING says: tools/sprites/victory_defeat.py draws the sprites and writes
## the setting, as the Logo's characters are set.
##
## The letters ease in one at a time, from the first: each drops into its place from DROP
## pixels above it and fades in as it comes, over letter_seconds, the next starting
## gap_seconds after the one before. The screen says how long the word has been showing
## (show_at()), so that a banner drawn again carries on where the last one was. With no
## letter_seconds, as in tests and screenshots, every letter is in its place at once.

const VICTORY: String = "victory"
const DEFEAT: String = "defeat"
## For each word, its letters' sprites in order, where each sets its cell from the left of the
## word, and the word's width, in the sprites' own pixels.
const SETTING: String = "res://ui/sprites/encounter/end_words.json"
## A letter's sprite, by its word and its letter.
const SPRITE: String = "res://ui/sprites/encounter/%s/%s.png"
const LETTER_SIZE: int = 32
const SCALE: int = 2
## How far above its place a letter starts, in the sprites' own pixels.
const DROP: int = 6

## How long a letter takes to ease into its place, and how long after one starts the next one
## does.
var letter_seconds: float = 0.0
var gap_seconds: float = 0.0

var _letters: Array[Texture2D] = []
var _places: Array[int] = []
var _seconds: float = 0.0


## [param word], VICTORY or DEFEAT, as large as it is drawn.
static func of(word: String) -> EndWord:
	var shown: EndWord = EndWord.new()
	var setting: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SETTING))[word]
	for letter: String in setting["letters"]:
		shown._letters.append(load(SPRITE % [word, letter]) as Texture2D)
	for place: float in setting["places"]:
		shown._places.append(int(place))
	shown.size = Vector2(int(setting["width"]), LETTER_SIZE) * SCALE
	return shown


## How far letter [param index] has eased into its place [param seconds] after the word starts
## to show, from 0 before it starts to 1 once it is there, slowing as it comes. With no
## [param letter_seconds] every letter is there at once.
static func eased_at(index: int, seconds: float, letter_seconds: float, gap_seconds: float) -> float:
	if letter_seconds <= 0.0:
		return 1.0
	var along: float = clampf((seconds - index * gap_seconds) / letter_seconds, 0.0, 1.0)
	return 1.0 - pow(1.0 - along, 3.0)


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Draws the word as it is [param seconds] after it starts to show.
func show_at(seconds: float) -> void:
	_seconds = seconds
	queue_redraw()


## Whether every letter is in its place.
func is_settled() -> bool:
	return eased_at(_letters.size() - 1, _seconds, letter_seconds, gap_seconds) >= 1.0


func _draw() -> void:
	for index: int in _letters.size():
		var eased: float = eased_at(index, _seconds, letter_seconds, gap_seconds)
		if eased <= 0.0:
			continue
		# A whole pixel of the sprite at a time, so the letter stays sharp as it drops.
		var drop: int = roundi((1.0 - eased) * DROP)
		var place: Vector2 = Vector2(_places[index], -drop) * SCALE
		draw_texture_rect(_letters[index], Rect2(place, Vector2.ONE * LETTER_SIZE * SCALE), false, Color(1, 1, 1, eased))
