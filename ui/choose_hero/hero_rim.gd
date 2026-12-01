class_name HeroRim
extends RefCounted
## The rim round the Hero's Portrait on Choose your Hero (milestone 22): the Measured rim,
## signed off from prototypes/choose_your_hero, painted one block to a pixel and drawn three
## screen pixels to a block, as the Steel Rim's bands are, so a Portrait at 9× has its pixels
## on the same grid. Its body is the frame round the opening, with the plaque that holds the
## name's cut-out rising from its top, the tray that holds the pips' sockets hanging from its
## bottom, and a tab standing out from each side with a socket for its arrow's button.
## Riveted brackets cover the frame's corners, a stepped crest stands on the plaque, and the
## crest turned over hangs from the tray. Raised parts are edged in the Steel Rim's near-black
## and lit from the top left; cut-outs and sockets are sunk. RESERVE blocks are kept clear
## above and below the frame for the crest and its mirror, and FLANK blocks at each side for
## the tabs. Every size here is in blocks.

## Screen pixels to a block.
const U: int = 3
const RESERVE: int = 8
const FLANK: int = 11
## The frame's sides and its top and bottom bars.
const SIDE: int = 9
const BAR: int = 9
## How far the plaque rises above the frame, and the tray hangs below it.
const RISE: int = 12
const TRAY_DROP: int = 11
const PLAQUE_WIDE: int = 64
## Where the name's cut-out stands in the plaque.
const SLOT_INSET: int = 3
const SLOT_TOP: int = 2
## The name's cut-out: tall enough that the name's line, its descenders and its shadow
## stand clear of its sunk edges.
const SLOT_TALL: int = 15
## The pips' sockets, and the tray's steel beyond the outer two.
const SOCKET: int = 14
const SOCKET_GAP: int = 1
const TRAY_PAD: int = 3
const TRAY_WIDE: int = SOCKET * 5 + SOCKET_GAP * 4 + TRAY_PAD * 2
## An arrow's button, its socket a block wider all round, BUTTON_OUT blocks in from the
## tab's outer edge, and TAB_PAD blocks of the tab's steel above and below the socket.
const BUTTON_WIDE: int = 12
const BUTTON_TALL: int = 28
const BUTTON_OUT: int = 2
const TAB_PAD: int = 3
const CORNER_STEPS: int = 3
const BRACKET_LEG: int = 14
## A bracket covers the frame's whole width and stands this many blocks proud of it.
const BRACKET_PROUD: int = 3
const SHADOW_DROP: Vector2i = Vector2i(1, 2)

const EDGE: Color = WindowLook.EDGE
const STEEL: Color = WindowLook.STEEL
const SHINE: Color = Color("#c4cad3")
const RECESS: Color = Color("#1e2228")
const SHADOW: Color = Color(0, 0, 0, 0.38)

## The opening's side, and the whole rim's width and height.
var opening: int
var width: int
var height: int
var _canvas: PackedColorArray = PackedColorArray()


## A rim round an opening [param opening_blocks] blocks square.
func _init(opening_blocks: int) -> void:
	opening = opening_blocks
	width = FLANK * 2 + SIDE * 2 + opening
	height = RESERVE * 2 + RISE + BAR * 2 + TRAY_DROP + opening


## [param rect], in blocks, in screen pixels.
func px(rect: Rect2i) -> Rect2:
	return Rect2(Vector2(rect.position * U), Vector2(rect.size * U))


## Where the Portrait shows.
func opening_rect() -> Rect2i:
	return Rect2i(FLANK + SIDE, RESERVE + RISE + BAR, opening, opening)


## The frame round the opening, its corners stepped.
func frame_rect() -> Rect2i:
	return Rect2i(FLANK, RESERVE + RISE, SIDE * 2 + opening, BAR * 2 + opening)


## The plaque rising from the frame's top, holding the name's cut-out.
func plaque_rect() -> Rect2i:
	return Rect2i(_centered(PLAQUE_WIDE), RESERVE, PLAQUE_WIDE, RISE + BAR)


## The name's cut-out.
func slot_rect() -> Rect2i:
	var plaque: Rect2i = plaque_rect()
	return Rect2i(plaque.position.x + SLOT_INSET, plaque.position.y + SLOT_TOP, PLAQUE_WIDE - SLOT_INSET * 2, SLOT_TALL)


## The tray hanging from the frame's bottom, holding the pips' sockets.
func tray_rect() -> Rect2i:
	return Rect2i(_centered(TRAY_WIDE), opening_rect().end.y, TRAY_WIDE, BAR + TRAY_DROP)


## The socket of the pip [param index] in WUBRG order, from 0.
func socket_rect(index: int) -> Rect2i:
	var across: int = SOCKET * 5 + SOCKET_GAP * 4
	var tray: Rect2i = tray_rect()
	return Rect2i(_centered(across) + index * (SOCKET + SOCKET_GAP), tray.position.y + floori((tray.size.y - SOCKET) / 2.0), SOCKET, SOCKET)


## The socket an arrow's button sits in, beside the middle of the opening.
func button_socket_rect(is_left: bool) -> Rect2i:
	var wide: int = BUTTON_WIDE + 2
	var tall: int = BUTTON_TALL + 2
	var top: int = opening_rect().get_center().y - floori(tall / 2.0)
	return Rect2i(BUTTON_OUT if is_left else width - BUTTON_OUT - wide, top, wide, tall)


## An arrow's button: what takes its clicks and what it draws on.
func button_rect(is_left: bool) -> Rect2i:
	return button_socket_rect(is_left).grow(-1)


## The tab standing out from the left side, or the right, round an arrow's socket.
func tab_rect(is_left: bool) -> Rect2i:
	var socket: Rect2i = button_socket_rect(is_left)
	return Rect2i(0 if is_left else width - FLANK - 2, socket.position.y - TAB_PAD, FLANK + 2, socket.size.y + TAB_PAD * 2)


## The rim, painted and drawn three screen pixels to a block, with nothing in its opening.
func paint() -> Image:
	_canvas.resize(width * height)
	_canvas.fill(Color(0, 0, 0, 0))
	var body: PackedByteArray = _body()
	var mounted: Array[PackedByteArray] = []
	var rivets: Array[Vector2i] = []
	for corner: int in 4:
		mounted.append(_bracket(corner, rivets))
	mounted.append(_crest(rivets))
	mounted.append(_pendant(rivets))
	var everything: PackedByteArray = body.duplicate()
	for part: PackedByteArray in mounted:
		_merge(everything, part)
	_shadow(everything)
	_raise(body, STEEL)
	for part: PackedByteArray in mounted:
		_raise(part, STEEL.lightened(0.08))
	var slot: PackedByteArray = _mask()
	_fill(slot, slot_rect(), 1)
	_step(slot, slot_rect(), 1, 15)
	_sink(slot, RECESS)
	for index: int in 5:
		var socket: PackedByteArray = _mask()
		_disc(socket, socket_rect(index))
		_sink(socket, RECESS)
	for is_left: bool in [true, false]:
		var socket: PackedByteArray = _mask()
		_fill(socket, button_socket_rect(is_left), 1)
		_step(socket, button_socket_rect(is_left), 1, 15)
		_sink(socket, RECESS)
	for at: Vector2i in rivets:
		_rivet(at)
	var image: Image = Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for y: int in height:
		for x: int in width:
			image.set_pixel(x, y, _canvas[y * width + x])
	image.resize(width * U, height * U, Image.INTERPOLATE_NEAREST)
	return image


func _body() -> PackedByteArray:
	var mask: PackedByteArray = _mask()
	var frame: Rect2i = frame_rect()
	_fill(mask, frame, 1)
	_step(mask, frame, CORNER_STEPS, 15)
	var plaque: PackedByteArray = _mask()
	_fill(plaque, plaque_rect(), 1)
	_step(plaque, plaque_rect(), 2, 1 | 2)
	_merge(mask, plaque)
	var tray: PackedByteArray = _mask()
	_fill(tray, tray_rect(), 1)
	_step(tray, tray_rect(), 2, 4 | 8)
	_merge(mask, tray)
	for is_left: bool in [true, false]:
		var tab: PackedByteArray = _mask()
		_fill(tab, tab_rect(is_left), 1)
		_step(tab, tab_rect(is_left), 2, (1 | 4) if is_left else (2 | 8))
		_merge(mask, tab)
	_fill(mask, opening_rect(), 0)
	return mask


## A riveted L of steel over one of the frame's corners: 0 top left, 1 top right, 2 bottom
## left, 3 bottom right.
func _bracket(corner: int, rivets: Array[Vector2i]) -> PackedByteArray:
	var frame: Rect2i = frame_rect().grow(BRACKET_PROUD)
	var thick: int = SIDE + BRACKET_PROUD
	var is_right: bool = corner % 2 == 1
	var is_bottom: bool = corner >= 2
	var x: int = frame.end.x - BRACKET_LEG if is_right else frame.position.x
	var y: int = frame.end.y - BRACKET_LEG if is_bottom else frame.position.y
	var square: Rect2i = Rect2i(x, y, BRACKET_LEG, BRACKET_LEG)
	var along: Rect2i = Rect2i(x, frame.end.y - thick if is_bottom else y, BRACKET_LEG, thick)
	var down: Rect2i = Rect2i(frame.end.x - thick if is_right else x, y, thick, BRACKET_LEG)
	var mask: PackedByteArray = _mask()
	_fill(mask, along, 1)
	_fill(mask, down, 1)
	_step(mask, square, CORNER_STEPS, 1 << corner)
	# A rivet near the end of each leg, in the middle of its width.
	var middle: int = floori((thick - 2) / 2.0)
	rivets.append(Vector2i(x + 1 if is_right else x + BRACKET_LEG - 3, along.position.y + middle))
	rivets.append(Vector2i(down.position.x + middle, y + 1 if is_bottom else y + BRACKET_LEG - 3))
	return mask


## A stepped peak standing on the plaque, a rivet at its heart.
func _crest(rivets: Array[Vector2i]) -> PackedByteArray:
	var mask: PackedByteArray = _mask()
	var middle: int = floori(width / 2.0)
	for row: int in RESERVE + 1:
		var half: int = 3 + row * 2
		_fill(mask, Rect2i(middle - half, row, half * 2, 1), 1)
	rivets.append(Vector2i(middle - 1, 3))
	return mask


## The crest turned over, hanging from the pips' tray.
func _pendant(rivets: Array[Vector2i]) -> PackedByteArray:
	var mask: PackedByteArray = _mask()
	var middle: int = floori(width / 2.0)
	for row: int in RESERVE + 1:
		var half: int = 3 + row * 2
		_fill(mask, Rect2i(middle - half, height - 1 - row, half * 2, 1), 1)
	rivets.append(Vector2i(middle - 1, height - 5))
	return mask


func _shadow(mask: PackedByteArray) -> void:
	for y: int in height:
		for x: int in width:
			if _has(mask, x - SHADOW_DROP.x, y - SHADOW_DROP.y):
				_canvas[y * width + x] = SHADOW


## Paints [param mask] raised in [param fill]: edged in near-black, its top and left lit
## and its bottom and right shaded, one block in from the edge.
func _raise(mask: PackedByteArray, fill: Color) -> void:
	for y: int in height:
		for x: int in width:
			if not _has(mask, x, y):
				continue
			var color: Color = fill
			if _is_edge(mask, x, y):
				color = EDGE
			elif not _has(mask, x, y - 2):
				color = fill.lightened(0.25)
			elif not _has(mask, x, y + 2):
				color = fill.darkened(0.32)
			elif not _has(mask, x - 2, y):
				color = fill.lightened(0.25)
			elif not _has(mask, x + 2, y):
				color = fill.darkened(0.32)
			_canvas[y * width + x] = color


## Paints [param mask] sunk in [param fill]: edged in near-black, shadowed under its top
## and left, and catching the light on its bottom and right.
func _sink(mask: PackedByteArray, fill: Color) -> void:
	for y: int in height:
		for x: int in width:
			if not _has(mask, x, y):
				continue
			var color: Color = fill
			if _is_edge(mask, x, y):
				color = EDGE
			elif not _has(mask, x, y - 2) or not _has(mask, x - 2, y):
				color = fill.darkened(0.45)
			elif not _has(mask, x, y + 2) or not _has(mask, x + 2, y):
				color = STEEL.darkened(0.35)
			_canvas[y * width + x] = color


func _rivet(at: Vector2i) -> void:
	_canvas[at.y * width + at.x] = SHINE
	_canvas[at.y * width + at.x + 1] = STEEL.lightened(0.2)
	_canvas[(at.y + 1) * width + at.x] = STEEL.lightened(0.2)
	_canvas[(at.y + 1) * width + at.x + 1] = EDGE


func _is_edge(mask: PackedByteArray, x: int, y: int) -> bool:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if not _has(mask, x + dx, y + dy):
				return true
	return false


func _mask() -> PackedByteArray:
	var made: PackedByteArray = PackedByteArray()
	made.resize(width * height)
	return made


func _has(mask: PackedByteArray, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height and mask[y * width + x] != 0


func _put(mask: PackedByteArray, x: int, y: int, value: int) -> void:
	if x >= 0 and y >= 0 and x < width and y < height:
		mask[y * width + x] = value


func _fill(mask: PackedByteArray, rect: Rect2i, value: int) -> void:
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			_put(mask, x, y, value)


func _merge(into: PackedByteArray, part: PackedByteArray) -> void:
	for index: int in into.size():
		if part[index] != 0:
			into[index] = 1


## Cuts [param rect]'s corners into steps [param steps] blocks deep: [param corners] says
## which, 1 top left, 2 top right, 4 bottom left, 8 bottom right.
func _step(mask: PackedByteArray, rect: Rect2i, steps: int, corners: int) -> void:
	for row: int in steps:
		for column: int in steps - row:
			if corners & 1:
				_put(mask, rect.position.x + column, rect.position.y + row, 0)
			if corners & 2:
				_put(mask, rect.end.x - 1 - column, rect.position.y + row, 0)
			if corners & 4:
				_put(mask, rect.position.x + column, rect.end.y - 1 - row, 0)
			if corners & 8:
				_put(mask, rect.end.x - 1 - column, rect.end.y - 1 - row, 0)


func _disc(mask: PackedByteArray, rect: Rect2i) -> void:
	var center: Vector2 = Vector2(rect.position) + Vector2(rect.size) / 2.0
	var radius: float = rect.size.x / 2.0 - 0.2
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if (Vector2(x + 0.5, y + 0.5) - center).length() <= radius:
				_put(mask, x, y, 1)


func _centered(across: int) -> int:
	return floori((width - across) / 2.0)
