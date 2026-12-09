class_name PackFace
extends Control
## A Pack as Choose your Packs draws it (game ADR 0124, signed off from
## prototypes/choose_packs): a sealed wrapper, Tall, in blocks of U screen pixels, with
## crimped seals at its top and bottom tinted in its colors (split left and right for two),
## its Face Card's art filling the face under a faint sheen, and its name on a dark band low on
## the face with its pips on the band's top edge. The art is cropped around the Pack's own focus
## point, or the card's when it has none. The card gallery draws Packs with it too.

## Screen pixels to each of the wrapper's blocks, and its size in blocks.
const U: int = 3
const WIDE: int = 96
const TALL: int = 152
## The seals, and how deep their teeth are cut, block by block along them.
const SEAL: int = 9
const TEETH: Array[int] = [2, 1, 0, 1]
## The band the name is on, in blocks, and how far above the bottom seal it sits.
const BAND_TALL: int = 16
const BAND_LIFT: int = 5
const NAME_SIZE: int = 26
const PIP: int = 32
const PIP_GAP: int = 10
const STEEL: Color = Color("#8a909a")
const NO_ART: Color = Color("#22252b")
const SHEEN: Color = Color(1, 1, 1, 0.06)
## Each color's tint for the seals, by MmCardTypes.CardColor; a seal is steel tinted this much.
const TINTS: Array[Color] = [Color("#e6dcae"), Color("#3f7fc9"), Color("#6a587a"), Color("#c8442c"), Color("#3c8f4f")]
const TINT: float = 0.6
## The pips' letters, by MmCardTypes.CardColor.
const PIPS: Array[String] = ["w", "u", "b", "r", "g"]

var pack: Pack = null
var _colors: Array[MmCardTypes.CardColor] = []
var _art: Texture2D = null
## The name and its shadow a block below it. Labels, not draw_string(): text the font draws
## only through draw_string() shows as blank bars until a Label has used it at that size.
var _name: Label = null
var _name_shadow: Label = null
## Over the name, drawing the pips.
var _pips: Control = null


## A face showing [param shown], its art cropped round its focus point.
static func of(shown: Pack) -> PackFace:
	var face: PackFace = PackFace.new()
	face.size = whole_size()
	face.custom_minimum_size = whole_size()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	face.show_pack(shown)
	return face


## A Pack's size on the screen.
static func whole_size() -> Vector2:
	return Vector2(WIDE * U, TALL * U)


## Where the Face Card's art is drawn on the face: between the seals and the sides.
static func art_rect() -> Rect2:
	return Rect2(U, SEAL * U, (WIDE - 2) * U, (TALL - SEAL * 2) * U)


## The point of [param shown]'s Face Card art its crop keeps as near its middle as it can: the
## Pack's own, or the card's.
static func focus_of(shown: Pack) -> Vector2:
	if shown.has_face_focus():
		return shown.face_focus
	return ArtLibrary.shared().focus(ArtLibrary.card_key(shown.face.name))


## Shows [param shown], its art cropped again round its focus point as it is now.
func show_pack(shown: Pack) -> void:
	pack = shown
	_colors = shown.colors()
	if _name == null:
		_name_shadow = _name_label(WindowLook.EDGE, U)
		_name = _name_label(SpoilsScreen.TEXT, 0)
		_pips = Control.new()
		_pips.size = whole_size()
		_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pips.draw.connect(_draw_pips)
		add_child(_pips)
	_name.text = shown.name
	_name_shadow.text = shown.name
	_pips.queue_redraw()
	_art = null
	var art: Texture2D = ArtLibrary.shared().texture(ArtLibrary.card_key(shown.face.name))
	if art != null:
		var whole: Vector2 = art.get_size()
		var region: Rect2 = ArtLibrary.crop(whole, art_rect().size, focus_of(shown))
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = art
		atlas.region = Rect2(region.position * whole, region.size * whole)
		_art = atlas
	queue_redraw()


func _draw() -> void:
	var art: Rect2 = art_rect()
	if _art != null:
		draw_texture_rect(_art, art, false)
	else:
		draw_rect(art, NO_ART)
	# A sheen across the foil, from the top right down to the left.
	draw_colored_polygon(PackedVector2Array([
		art.position + Vector2(art.size.x * 0.55, 0), art.position + Vector2(art.size.x * 0.8, 0),
		art.position + Vector2(art.size.x * 0.2, art.size.y), art.position + Vector2(-art.size.x * 0.05, art.size.y),
	]), SHEEN)
	_block(0, SEAL, 1, TALL - SEAL * 2, WindowLook.EDGE)
	_block(WIDE - 1, SEAL, 1, TALL - SEAL * 2, WindowLook.EDGE)
	for x: int in WIDE:
		var cut: int = TEETH[x % TEETH.size()]
		var steel: Color = _seal_color(x)
		var ridge: Color = steel.darkened(0.22) if x % 3 == 0 else steel
		_block(x, cut, 1, SEAL - cut, ridge)
		_block(x, cut, 1, 1, WindowLook.EDGE)
		_block(x, TALL - SEAL, 1, SEAL - cut, ridge)
		_block(x, TALL - 1 - cut, 1, 1, WindowLook.EDGE)
		if x % 2 == 0:
			_block(x, SEAL - 4, 1, 1, steel.lightened(0.3))
			_block(x, TALL - SEAL + 3, 1, 1, steel.lightened(0.3))
	_block(0, SEAL - 1, WIDE, 1, WindowLook.EDGE)
	_block(0, TALL - SEAL, WIDE, 1, WindowLook.EDGE)
	# The name on a band low on the face, the pips sitting on its top edge.
	var band_top: int = TALL - SEAL - BAND_TALL - BAND_LIFT
	draw_rect(Rect2(U, band_top * U, (WIDE - 2) * U, BAND_TALL * U), Color(WindowLook.EDGE, 0.85))
	for x: int in range(1, WIDE - 1):
		_block(x, band_top, 1, 1, _seal_color(x))
		_block(x, band_top + BAND_TALL - 1, 1, 1, _seal_color(x))


func _block(x: int, y: int, wide: int, tall: int, color: Color) -> void:
	draw_rect(Rect2(x * U, y * U, wide * U, tall * U), color)


## The steel at block [param x] across, tinted by the color of that part of the Pack: plain
## steel for a colorless Pack.
func _seal_color(x: int) -> Color:
	if _colors.is_empty():
		return STEEL
	var color: MmCardTypes.CardColor = _colors[mini(x * _colors.size() / WIDE, _colors.size() - 1)]
	return STEEL.lerp(TINTS[color], TINT)


## A label for the name, in [param color], centered across the band with its baseline
## centered in it, [param drop] pixels lower.
func _name_label(color: Color, drop: int) -> Label:
	var font: Font = UiText.bold()
	var band_top: int = TALL - SEAL - BAND_TALL - BAND_LIFT
	var box: Rect2 = Rect2(U, (band_top + 2) * U, (WIDE - 2) * U, (BAND_TALL - 1) * U)
	var baseline: float = box.position.y + (box.size.y + font.get_ascent(NAME_SIZE) - font.get_descent(NAME_SIZE)) / 2.0
	var label: Label = Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", NAME_SIZE)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(box.position.x, baseline - font.get_ascent(NAME_SIZE) + drop)
	label.size = Vector2(box.size.x, font.get_height(NAME_SIZE))
	add_child(label)
	return label


## The pips in a row on the band's top edge, centered across the face, each on a round dark
## socket.
func _draw_pips() -> void:
	var middle: Vector2 = Vector2(WIDE * U / 2.0, (TALL - SEAL - BAND_TALL - BAND_LIFT) * U)
	var step: float = PIP + PIP_GAP
	var left: float = middle.x - step * (_colors.size() - 1) / 2.0
	for index: int in _colors.size():
		var at: Vector2 = Vector2(left + step * index, middle.y)
		_pips.draw_circle(at, PIP / 2.0 + 4, WindowLook.EDGE)
		_pips.draw_texture_rect(ManaSymbols.texture(PIPS[_colors[index]]),
			Rect2(at - Vector2(PIP, PIP) / 2.0, Vector2(PIP, PIP)), false)
