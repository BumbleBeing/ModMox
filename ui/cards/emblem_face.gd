class_name EmblemFace
extends Control
## An Emblem drawn in full, in the Inspector (ADR 0033, A533, as game ADR 0112 amends it):
## its name, under it its Emblem Picture, and under that a type line that reads "Emblem" and
## the artist's credit where the picture is a card's art. It has no border and no rules text
## of its own, since the Inspector's Card Text is under it, and no Rarity glow. An Emblem
## with no picture shows a gray box. One granted a sprite, its Armor's Armor Icon or a
## Portrait, shows it in the middle of the picture's box on a dark ground, a whole number of
## screen pixels to each of its own.

## The face as it was designed, which every part is scaled from.
const DESIGN: Vector2 = Vector2(388, 369)
const NO_ART_COLOR: Color = Color("#6b7280")
## What a sprite stands on: the picture's box, darker than the Inspector round it.
const SPRITE_GROUND_COLOR: Color = Color("#1d2027")
## Where each part is drawn, on the face as designed. The picture is as wide as the face.
const NAME_BOX: Rect2 = Rect2(0, 0, 388, 30)
const ART_BOX: Rect2 = Rect2(0, 34, 388, 291)
const TYPE_LINE_BOX: Rect2 = Rect2(0, 329, 388, 22)
const CREDIT_BOX: Rect2 = Rect2(0, 351, 388, 18)
## What marks a Spent ability wherever an Emblem's rules text is written.
const USED_SUFFIX: String = " (used)"

var _look: CardLook
var _scale: float = 1.0
var _name: Label
var _type_line: Label
var _art: TextureRect = null
var _no_art: ColorRect = null
var _sprite: TextureRect = null
var _sprite_ground: ColorRect = null
var _credit: Label = null


## Draws [param look], an Emblem's, [param height] pixels tall.
func setup(look: CardLook, height: float) -> void:
	_look = look
	_scale = height / DESIGN.y
	size = DESIGN * _scale
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = _label(look.name, 22, Color.WHITE, NAME_BOX)
	_name.add_theme_font_override("font", CardFonts.title())
	_name.clip_text = true
	var art_box: Rect2 = _scaled(ART_BOX)
	var texture: Texture2D = ArtLibrary.shared().cropped(look.art_key, art_box.size) if look.art_key != "" else null
	if look.sprite != null:
		_sprite_ground = ColorRect.new()
		_sprite_ground.color = SPRITE_GROUND_COLOR
		_sprite_ground.position = art_box.position
		_sprite_ground.size = art_box.size
		_sprite_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_sprite_ground)
		_sprite = CardShapes.image(look.sprite, sprite_rect(look.sprite.get_size(), art_box))
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_sprite)
	elif texture != null:
		_art = CardShapes.image(texture, art_box)
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_art)
	else:
		_no_art = ColorRect.new()
		_no_art.color = NO_ART_COLOR
		_no_art.position = art_box.position
		_no_art.size = art_box.size
		_no_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_no_art)
	_type_line = _label(look.held_type_line(), 18, Color("#e4e7ee"), TYPE_LINE_BOX)
	var artist: String = ArtLibrary.shared().artist(look.art_key) if _art != null else ""
	if artist != "":
		_credit = _label("Illus. " + artist, 12, Color("#c3c9d6"), CREDIT_BOX)


## Where a sprite [param sprite_size] pixels each way is drawn in [param box]: in its
## middle, as many whole screen pixels to each of its own as fit, and never fewer than one.
static func sprite_rect(sprite_size: Vector2, box: Rect2) -> Rect2:
	var pixel: float = maxf(1.0, floorf(minf(box.size.x / sprite_size.x, box.size.y / sprite_size.y)))
	var drawn: Vector2 = sprite_size * pixel
	return Rect2((box.position + (box.size - drawn) / 2.0).round(), drawn)


## The look it was drawn from.
func look() -> CardLook:
	return _look


## The Emblem's name, as drawn.
func name_text() -> String:
	return _name.text


## The type line, which reads "Emblem".
func type_line_text() -> String:
	return _type_line.text


## Whether it shows a picture, art or a sprite; without one it shows the gray box.
func has_art() -> bool:
	return _art != null or _sprite != null


## The card art it shows, as drawn, or null for an Emblem drawn with a sprite or with none.
func art() -> TextureRect:
	return _art


## The sprite it was granted, as drawn, or null for an Emblem drawn from art or with none.
func sprite() -> TextureRect:
	return _sprite


## The dark ground its sprite stands on, the size of the art's box, or null.
func sprite_ground() -> ColorRect:
	return _sprite_ground


## The gray box of an Emblem with no art, or null.
func no_art_box() -> ColorRect:
	return _no_art


## The artist's credit, or "" for an Emblem with no art.
func credit_text() -> String:
	return _credit.text if _credit != null else ""


func _scaled(design: Rect2) -> Rect2:
	return Rect2(design.position * _scale, design.size * _scale)


func _label(text: String, font_size: int, color: Color, design: Rect2) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.position = design.position * _scale
	label.size = design.size * _scale
	label.add_theme_font_size_override("font_size", int(round(font_size * _scale)))
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label
