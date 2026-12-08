extends Control
## PROTOTYPE (Choose your Packs, game ADR 0124): the screen after Choose your Hero's Begin Run,
## where the Hero takes two Packs, one from each of two offers of three. It answers "how
## should Choose your Packs look and feel?", and nothing else: no run is begun, nothing is
## saved, and the six Packs are made up in this file from cards in Content, only their names,
## colors and Face Cards, as the screen shows nothing more. Throwaway: it stays here until the
## entry's port, which is test-first in ui/, then goes to a throwaway branch,
## prototype/choose-packs, and is deleted.
##
## As agreed in the design round: one Steel Rim window, Dither Shaded, centered over the Menu
## Backdrop and titled "Choose your Packs" through both offers. Three Packs side by side, each
## its Face Card's art alone in a frame made for Packs, with its name and its colors' pips.
## Under them, two slots shaped for a Pack, which fill as the Packs are taken, each taken
## Pack's name beside its slot: the first's to the left of the first slot, the second's to the
## right of the second (the user's change after the sign-off). The second offer follows the first pick at once. After the second pick the deckbuilder would
## open on the Deck named after both Packs ("Goblins & Angels"); here the legend says so.
## Koth's first offer is three Packs holding red, one of them red and white; the second is
## three of any colors. There is no Back.
##
## Signed off by the user on 2026-12-06, the defaults here: the Wrapper, Tall, taken with a
## click on the Pack, its seals in its colors, and the taken Pack flying into its slot while
## the next three fade in. A Face Card's crop is to be aimed by a focus point of the Pack's
## own, falling back to the card's (Llanowar Elves, cropped round the card's, shows an ear).
##
## godot --path . res://prototypes/choose_packs/choose_packs.tscn
##
## Keys (the legend at the bottom left says what is on):
##   F: the Pack's frame, a sealed Wrapper (crimped seals at its top and bottom; picked) or a
##     Rim of the Steel Rim's steel (the name in a cut-out, the pips in a tray), as Choose your
##     Hero's.
##   W: the Pack's shape, Tall as a booster is (picked), or Broad, showing more of the Face
##     Card's art, which is drawn wider than it is tall.
##   T: how a Pack is taken: a click on the Pack, which rises under the cursor (picked), or
##     the Trove's Take button under each.
##   C: the Pack's colors on its frame (its seals, or a stripe in its rim; picked), or plain
##     steel.
##   M: the taken Pack flying into its slot and the next three fading in (picked), or a plain
##     cut.
##   H: the Hint, in a plain note at the bottom right (Hints are not built yet).
##   R: start again.
## For a picture: --shot=/absolute/path.png [--after=1.0] [--frame=rim] [--broad]
##   [--take=button] [--plain] [--no-hint] [--hover=0|1|2] [--picked=1] or [--picked=1,0] (the Packs taken,
##   by their place in each offer); add --resolution 1920x1080 before -- for full size.
## --content offers the Packs in content/packs/ in place of the made-up ones: the first three
##   by name, then the next three, each cropped round its own focus point if it has one.

## The made-up Packs: a name, its colors in WUBRG order, and its Face Card's art key.
const PACKS: Array[Dictionary] = [
	{"name": "Goblins", "colors": ["r"], "face": "goblin_instigator"},
	{"name": "Dragons", "colors": ["r"], "face": "rapacious_dragon"},
	{"name": "Daredevils", "colors": ["w", "r"], "face": "minecart_daredevil"},
	{"name": "Angels", "colors": ["w"], "face": "angel_of_invention"},
	{"name": "Faeries", "colors": ["u"], "face": "cloud_of_faeries"},
	{"name": "Elves", "colors": ["g"], "face": "llanowar_elves"},
]
## Koth's two offers, by place in PACKS.
const OFFERS: Array[Array] = [[0, 1, 2], [3, 4, 5]]
## The pips' letters, by MmCardTypes.CardColor.
const COLOR_LETTERS: Array[String] = ["w", "u", "b", "r", "g"]

## The screen's words, as agreed with the user before this prototype was built.
const TITLE: String = "Choose your Packs"
const HINT: String = "Each Pack holds 20 cards built around a theme. Choose one of these three, then one of three more: together they are your first Deck."
## The Trove's word, already agreed.
const TAKE: String = "Take"

## A Pack's width in blocks, Tall or Broad; Broad shows more of a Face Card's art, which is drawn
## wider than it is tall.
const TALL_WIDE: int = 96
const BROAD_WIDE: int = 128
## How far a Pack rises under the cursor: three blocks.
const LIFT: int = 9
## A Pack in its slot is drawn this much smaller.
const MINI: float = 0.25
const SLOT_PAD: int = 6
## A taken Pack's name beside its slot: as wide as the longest name needs, the same on both
## sides so that the slots stay centered, in the Pack's own name's size.
const SLOT_NAME_WIDE: int = 320
const SLOT_NAME_GAP: int = 16
const PACK_GAP: int = 48
const ROW_GAP: int = 16
const TITLE_SIZE: int = 36
const LEGEND_SIZE: int = 18
const HINT_SIZE: int = 20
const HINT_WIDE: int = 440
const TEXT: Color = SpoilsScreen.TEXT
const MUTED: Color = CreditsScreen.MUTED
const MOVE_TIME: float = 0.35
const FADE_TIME: float = 0.2

var _is_wrapper: bool = true
var _is_click: bool = true
var _is_tinted: bool = true
var _has_motion: bool = true
var _has_hint: bool = true
var _is_broad: bool = false
## The Packs offered and the two offers: the made-up ones, or with --content those in Content.
var _packs: Array[Dictionary] = PACKS
var _offers: Array[Array] = OFFERS
## The Packs taken so far, by place in _packs.
var _picks: Array[int] = []
var _is_busy: bool = false
var _window: PanelContainer = null
var _row: HBoxContainer = null
var _cells: Array[PackCell] = []
var _slots: Array[PackSlot] = []
## The taken Packs' names, the first's left of its slot and the second's right of its own.
var _slot_names: Array[Label] = []
var _overlay: Control = null
var _hint: PanelContainer = null
var _legend: Label = null
var _shot: String = ""
var _after: float = 1.0
var _clock: float = 0.0
var _hover_pose: int = -1
var _picked_pose: Array[int] = []


func _ready() -> void:
	_read_arguments()
	if _shot != "":
		get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var backdrop: MenuBackdrop = MenuBackdrop.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_window = PanelContainer.new()
	WindowLook.shade(_window)
	center.add_child(_window)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", ROW_GAP)
	_window.add_child(column)
	column.add_child(_text(TITLE, TITLE_SIZE, TEXT, true))
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", PACK_GAP)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_row)
	var slots: HBoxContainer = HBoxContainer.new()
	slots.add_theme_constant_override("separation", SLOT_NAME_GAP)
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(slots)
	for index: int in 2:
		var slot: PackSlot = PackSlot.new()
		var label: Label = _text("", PackFace.NAME_SIZE, TEXT, true)
		label.custom_minimum_size = Vector2(SLOT_NAME_WIDE, 0)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if index == 0 else HORIZONTAL_ALIGNMENT_LEFT
		if index == 0:
			slots.add_child(label)
			slots.add_child(slot)
		else:
			slots.add_child(slot)
			slots.add_child(label)
		_slots.append(slot)
		_slot_names.append(label)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_hint = _hint_note()
	add_child(_hint)
	_legend = _text("", LEGEND_SIZE, MUTED, false)
	_legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(_legend)
	_legend.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_legend.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_legend.offset_left = 16
	_legend.offset_right = 16
	_legend.offset_top = -16
	_legend.offset_bottom = -16
	for place: int in _picked_pose:
		_picks.append(_offers[_picks.size()][place])
	_rebuild()
	if _hover_pose >= 0 and _hover_pose < _cells.size():
		_cells[_hover_pose].lift = 1.0


func _process(delta: float) -> void:
	if _shot == "":
		return
	_clock += delta
	if _clock >= _after:
		_take_shot()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _is_busy:
		return
	match key.keycode:
		KEY_F:
			_is_wrapper = not _is_wrapper
			_rebuild()
		KEY_T:
			_is_click = not _is_click
			_rebuild()
		KEY_C:
			_is_tinted = not _is_tinted
			_rebuild()
		KEY_W:
			_is_broad = not _is_broad
			_rebuild()
		KEY_M:
			_has_motion = not _has_motion
			_write_legend()
		KEY_H:
			_has_hint = not _has_hint
			_hint.visible = _has_hint
			_write_legend()
		KEY_R:
			_picks.clear()
			_rebuild()


func _read_arguments() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shot="):
			_shot = argument.trim_prefix("--shot=")
		elif argument.begins_with("--after="):
			_after = float(argument.trim_prefix("--after="))
		elif argument == "--frame=rim":
			_is_wrapper = false
		elif argument == "--take=button":
			_is_click = false
		elif argument == "--broad":
			_is_broad = true
		elif argument == "--content":
			_read_content_packs()
		elif argument == "--plain":
			_is_tinted = false
		elif argument == "--no-hint":
			_has_hint = false
		elif argument.begins_with("--hover="):
			_hover_pose = int(argument.trim_prefix("--hover="))
		elif argument.begins_with("--picked="):
			for place: String in argument.trim_prefix("--picked=").split(","):
				if _picked_pose.size() < 2:
					_picked_pose.append(clampi(int(place), 0, 2))


## The Packs in Content as the made-up ones are written, offered three and three by name.
func _read_content_packs() -> void:
	var found: Array[Dictionary] = []
	for pack: Pack in ContentPacks.all():
		var letters: Array[String] = []
		for color: MmCardTypes.CardColor in pack.colors():
			letters.append(COLOR_LETTERS[color])
		var entry: Dictionary = {"name": pack.name, "colors": letters, "face": ArtLibrary.card_key(pack.face.name)}
		if pack.has_face_focus():
			entry["focus"] = pack.face_focus
		found.append(entry)
	_packs = found
	_offers = [range(0, mini(3, found.size())), range(3, mini(6, found.size()))]


## The three Packs on offer now, by place in _packs, or none once both are taken.
func _offer() -> Array:
	return _offers[_picks.size()] if _picks.size() < 2 else []


## Builds the row and the slots again for the picks so far and what is on.
func _rebuild() -> void:
	for index: int in _slots.size():
		var slot: PackSlot = _slots[index]
		slot.custom_minimum_size = _pack_size() * MINI + Vector2(SLOT_PAD, SLOT_PAD) * 2
		slot.show_pack(_face(_picks[index]) if index < _picks.size() else null)
		_show_slot_name(index, false)
	_show_offer(false)
	_hint.visible = _has_hint
	_write_legend()


## The row of the Packs on offer, faded in when [param fades]. The row keeps its size once
## both are taken, so the window never moves.
func _show_offer(fades: bool) -> void:
	for child: Node in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	_cells.clear()
	var take_room: float = 0.0 if _is_click else TroveLook.TAKE_SIZE.y + ROW_GAP
	_row.custom_minimum_size = Vector2(_pack_size().x * 3 + PACK_GAP * 2, _pack_size().y + LIFT + take_room)
	var offer: Array = _offer()
	for place: int in offer.size():
		var stack: VBoxContainer = VBoxContainer.new()
		stack.add_theme_constant_override("separation", ROW_GAP)
		_row.add_child(stack)
		var cell: PackCell = PackCell.new()
		cell.custom_minimum_size = _pack_size() + Vector2(0, LIFT)
		cell.face = _face(offer[place])
		cell.add_child(cell.face)
		cell.lift = 0.0
		stack.add_child(cell)
		_cells.append(cell)
		if _is_click:
			cell.mouse_filter = Control.MOUSE_FILTER_STOP
			cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			cell.mouse_entered.connect(func() -> void: _hover(cell, true))
			cell.mouse_exited.connect(func() -> void: _hover(cell, false))
			cell.gui_input.connect(func(event: InputEvent) -> void:
				var press: InputEventMouseButton = event as InputEventMouseButton
				if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
					_take(place))
		else:
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var button: Button = _take_button()
			button.pressed.connect(func() -> void: _take(place))
			stack.add_child(button)
		if fades:
			stack.modulate.a = 0.0
			create_tween().tween_property(stack, "modulate:a", 1.0, FADE_TIME)


## A Pack's size on the screen, in the shape on.
func _pack_size() -> Vector2:
	return Vector2((BROAD_WIDE if _is_broad else TALL_WIDE) * PackFace.U, PackFace.TALL * PackFace.U)


## A Pack's face as the frame on draws it.
func _face(pack: int) -> PackFace:
	var face: PackFace = PackFace.new()
	face.pack = _packs[pack]
	face.is_wrapper = _is_wrapper
	face.is_tinted = _is_tinted
	face.wide = BROAD_WIDE if _is_broad else TALL_WIDE
	face.size = _pack_size()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	face.load_art()
	return face


func _hover(cell: PackCell, is_over: bool) -> void:
	if _is_busy or _shot != "":
		return
	var tween: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(cell, "lift", 1.0 if is_over else 0.0, HoverEase.TIME)


## Takes the Pack at [param place] in the offer: it goes into the next slot and the next
## offer follows at once, or after the second, the deckbuilder would open.
func _take(place: int) -> void:
	if _is_busy or _picks.size() >= 2:
		return
	var pack: int = _offer()[place]
	var slot: PackSlot = _slots[_picks.size()]
	_picks.append(pack)
	if not _has_motion:
		slot.show_pack(_face(pack))
		_show_slot_name(_picks.size() - 1, false)
		_show_offer(false)
		_after_picks()
		return
	_is_busy = true
	var cell: PackCell = _cells[place]
	var flier: PackFace = _face(pack)
	_overlay.add_child(flier)
	flier.global_position = cell.face.global_position
	cell.face.visible = false
	var tween: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(flier, "global_position", slot.global_position + Vector2(SLOT_PAD, SLOT_PAD), MOVE_TIME)
	tween.tween_property(flier, "scale", Vector2(MINI, MINI), MOVE_TIME)
	for other: int in _cells.size():
		if other != place:
			tween.tween_property(_cells[other].get_parent(), "modulate:a", 0.0, FADE_TIME)
	if not _is_click:
		tween.tween_property(cell.get_parent().get_child(1), "modulate:a", 0.0, FADE_TIME)
	await tween.finished
	flier.queue_free()
	slot.show_pack(_face(pack))
	_show_slot_name(_picks.size() - 1, true)
	_show_offer(true)
	_is_busy = false
	_after_picks()


## Shows the name of the Pack taken into slot [param index] beside it, or nothing while the
## slot is empty; faded in when [param fades], as the next offer is.
func _show_slot_name(index: int, fades: bool) -> void:
	var label: Label = _slot_names[index]
	label.text = str(_packs[_picks[index]]["name"]) if index < _picks.size() else ""
	label.modulate.a = 0.0 if fades else 1.0
	if fades:
		create_tween().tween_property(label, "modulate:a", 1.0, FADE_TIME)


func _after_picks() -> void:
	_write_legend()
	if _picks.size() == 2:
		print("Choose your Packs: the deckbuilder would open on the Deck \"%s\"." % _deck_name())


## The first Deck's name, as agreed: the first Pack's name, " & ", then the second's.
func _deck_name() -> String:
	return "%s & %s" % [_packs[_picks[0]]["name"], _packs[_picks[1]]["name"]]


func _write_legend() -> void:
	var lines: String = "Prototype    F Frame: %s    W Shape: %s    T Take: %s    C Colors on the frame: %s    M Motion: %s    H Hint: %s    R Start again" % [
		"Wrapper" if _is_wrapper else "Rim",
		"Broad" if _is_broad else "Tall",
		"click the Pack" if _is_click else "Take button",
		"on" if _is_tinted else "off",
		"on" if _has_motion else "off",
		"on" if _has_hint else "off",
	]
	if _picks.size() == 2:
		lines += "\nBoth taken: the deckbuilder would open now on the Deck \"%s\"." % _deck_name()
	_legend.text = lines


func _take_shot() -> void:
	var path: String = _shot
	_shot = ""
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


## The Hint, in a plain note at the bottom right: the Hints are an entry of their own.
func _hint_note() -> PanelContainer:
	var note: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.08, 0.1, 0.92)
	style.border_color = WindowLook.STEEL
	style.set_border_width_all(2)
	style.set_content_margin_all(14)
	note.add_theme_stylebox_override("panel", style)
	var words: Label = _text(HINT, HINT_SIZE, TEXT, false)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(HINT_WIDE, 0)
	note.add_child(words)
	# Pinned 16 pixels in from the bottom right corner, growing up and to the left to fit.
	note.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	note.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	note.offset_left = -16
	note.offset_right = -16
	note.offset_top = -16
	note.offset_bottom = -16
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return note


## The Trove's Take button.
func _take_button() -> Button:
	var button: Button = Button.new()
	button.text = TAKE
	button.custom_minimum_size = TroveLook.TAKE_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UiText.bold())
	button.add_theme_font_size_override("font_size", TroveLook.TAKE_FONT)
	SteelFrame.frame_roomy(button, SpoilsScreen.BUTTON_FILL, int(TroveLook.TAKE_SIZE.y))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
			"font_focus_color"]:
		button.add_theme_color_override(state, Color.WHITE)
	return button


func _text(words: String, font_size: int, color: Color, is_bold: bool) -> Label:
	var label: Label = Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if is_bold:
		label.add_theme_font_override("font", UiText.bold())
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## A Pack offered: its face, risen by [member lift] (0 at rest, 1 under the cursor) over its
## shadow.
class PackCell extends Control:
	var face: PackFace = null
	var lift: float = 0.0:
		set(value):
			lift = value
			if face != null:
				face.position = Vector2(0, 9 * (1.0 - lift))
			queue_redraw()

	func _draw() -> void:
		if face == null or not face.visible:
			return
		var drop: float = 2 + 5 * lift
		draw_rect(Rect2(Vector2(6, 9 + drop), face.size - Vector2(12, 0)), Color(0, 0, 0, 0.18 + 0.14 * lift))


## A slot for a Pack taken, set into the window: a faint outline of a Pack while empty.
class PackSlot extends Control:
	var _face: PackFace = null

	func show_pack(face: PackFace) -> void:
		if _face != null:
			remove_child(_face)
			_face.queue_free()
		_face = face
		if face != null:
			face.scale = Vector2(0.25, 0.25)
			face.position = Vector2(6, 6)
			add_child(face)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), WindowLook.FILL.darkened(0.45))
		draw_rect(Rect2(Vector2.ZERO, size), WindowLook.EDGE, false, 3.0)
		if _face == null:
			draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), Color(WindowLook.STEEL, 0.35), false, 2.0)


## A Pack's face, drawn in blocks of U screen pixels: its Face Card's art in a frame, its
## name and its colors' pips.
class PackFace extends Control:
	const U: int = 3
	const TALL: int = 152
	## The Wrapper's seals, and how deep their teeth are cut.
	const SEAL: int = 9
	const TEETH: Array[int] = [2, 1, 0, 1]
	## The Rim's frame, edge to opening.
	const FRAME: int = 8
	const NAME_SIZE: int = 26
	const PIP: int = 32
	const STEEL: Color = Color("#8a909a")
	const STEEL_LIGHT: Color = Color("#aeb4be")
	const STEEL_DARK: Color = Color("#555a63")
	const SUNK: Color = Color("#0d0f13")
	const TINTS: Dictionary = {
		"w": Color("#e6dcae"), "u": Color("#3f7fc9"), "b": Color("#6a587a"),
		"r": Color("#c8442c"), "g": Color("#3c8f4f"),
	}

	var pack: Dictionary = {}
	## How many blocks across: TALL_WIDE or BROAD_WIDE.
	var wide: int = 96
	var is_wrapper: bool = true
	var is_tinted: bool = true
	var _art: Texture2D = null

	func load_art() -> void:
		var box: Vector2 = _art_rect().size
		_art = ArtLibrary.shared().cropped(str(pack["face"]), box)
		if pack.has("focus") and _art != null:
			# The Pack's own focus point, in place of the card's.
			var whole: Texture2D = (_art as AtlasTexture).atlas
			var region: Rect2 = ArtLibrary.crop(whole.get_size(), box, pack["focus"])
			(_art as AtlasTexture).region = Rect2(region.position * whole.get_size(), region.size * whole.get_size())

	func _draw() -> void:
		if is_wrapper:
			_draw_wrapper()
		else:
			_draw_rim()

	func _art_rect() -> Rect2:
		if is_wrapper:
			return Rect2(U, SEAL * U, (wide - 2) * U, (TALL - SEAL * 2) * U)
		return Rect2(FRAME * U, FRAME * U, (wide - FRAME * 2) * U, (TALL - FRAME * 2) * U)

	func _block(x: int, y: int, wide: int, tall: int, color: Color) -> void:
		draw_rect(Rect2(x * U, y * U, wide * U, tall * U), color)

	## The pack's colors' tints, left to right, or the steel's for a colorless Pack or with
	## the colors off.
	func _tints() -> Array[Color]:
		var tints: Array[Color] = []
		if is_tinted:
			for color: String in pack["colors"]:
				tints.append(TINTS[color])
		if tints.is_empty():
			tints.append(STEEL)
		return tints

	## The steel at block [param x] across, tinted by the color of that part of the Pack.
	func _seal_color(x: int) -> Color:
		var tints: Array[Color] = _tints()
		var tint: Color = tints[mini(x * tints.size() / wide, tints.size() - 1)]
		return tint if tint == STEEL else STEEL.lerp(tint, 0.6)

	func _draw_art() -> void:
		var rect: Rect2 = _art_rect()
		if _art != null:
			draw_texture_rect(_art, rect, false)
		else:
			draw_rect(rect, Color("#22252b"))

	func _draw_wrapper() -> void:
		_draw_art()
		# A sheen across the foil, from the top right down to the left.
		var art: Rect2 = _art_rect()
		var sheen: PackedVector2Array = PackedVector2Array([
			art.position + Vector2(art.size.x * 0.55, 0), art.position + Vector2(art.size.x * 0.8, 0),
			art.position + Vector2(art.size.x * 0.2, art.size.y), art.position + Vector2(-art.size.x * 0.05, art.size.y),
		])
		draw_colored_polygon(sheen, Color(1, 1, 1, 0.06))
		_block(0, SEAL, 1, TALL - SEAL * 2, WindowLook.EDGE)
		_block(wide - 1, SEAL, 1, TALL - SEAL * 2, WindowLook.EDGE)
		for x: int in wide:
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
		_block(0, SEAL - 1, wide, 1, WindowLook.EDGE)
		_block(0, TALL - SEAL, wide, 1, WindowLook.EDGE)
		# The name on a band low on the face, the pips sitting on its top edge.
		var band_tall: int = 16
		var band_top: int = TALL - SEAL - band_tall - 5
		draw_rect(Rect2(U, band_top * U, (wide - 2) * U, band_tall * U), Color(WindowLook.EDGE, 0.85))
		for x: int in range(1, wide - 1):
			_block(x, band_top, 1, 1, _seal_color(x))
			_block(x, band_top + band_tall - 1, 1, 1, _seal_color(x))
		_draw_name(Rect2(U, (band_top + 2) * U, (wide - 2) * U, (band_tall - 1) * U))
		_draw_pips(Vector2(wide * U / 2.0, band_top * U), true)

	func _draw_rim() -> void:
		_block(0, 0, wide, TALL, WindowLook.EDGE)
		_block(1, 1, wide - 2, TALL - 2, STEEL)
		_block(1, 1, wide - 2, 1, STEEL_LIGHT)
		_block(1, 1, 1, TALL - 2, STEEL_LIGHT)
		_block(1, TALL - 2, wide - 2, 1, STEEL_DARK)
		_block(wide - 2, 1, 1, TALL - 2, STEEL_DARK)
		if is_tinted:
			# A stripe of the Pack's colors round the frame, halfway in.
			for x: int in range(3, wide - 3):
				_block(x, 4, 1, 1, _seal_color(x))
				_block(x, TALL - 5, 1, 1, _seal_color(x))
			for y: int in range(4, TALL - 4):
				_block(3, y, 1, 1, _seal_color(3))
				_block(wide - 4, y, 1, 1, _seal_color(wide - 4))
		_block(FRAME - 1, FRAME - 1, wide - (FRAME - 1) * 2, TALL - (FRAME - 1) * 2, WindowLook.EDGE)
		_draw_art()
		for corner: Vector2i in [Vector2i(1, 1), Vector2i(wide - 6, 1), Vector2i(1, TALL - 6), Vector2i(wide - 6, TALL - 6)]:
			_block(corner.x, corner.y, 5, 5, WindowLook.EDGE)
			_block(corner.x + 1, corner.y + 1, 3, 3, STEEL_LIGHT)
			_block(corner.x + 2, corner.y + 2, 2, 2, STEEL_DARK)
		# The plaque at the top, holding the name in a cut-out.
		var plaque_wide: int = 74
		var plaque_x: int = (wide - plaque_wide) / 2
		_block(plaque_x, 2, plaque_wide, 19, WindowLook.EDGE)
		_block(plaque_x + 1, 3, plaque_wide - 2, 17, STEEL)
		_block(plaque_x + 1, 3, plaque_wide - 2, 1, STEEL_LIGHT)
		_block(plaque_x + 1, 19, plaque_wide - 2, 1, STEEL_DARK)
		_block(plaque_x + 3, 5, plaque_wide - 6, 13, SUNK)
		_block(plaque_x + 3, 5, plaque_wide - 6, 1, Color.BLACK)
		_draw_name(Rect2((plaque_x + 3) * U, 6 * U, (plaque_wide - 6) * U, 12 * U))
		# The tray at the bottom, holding the pips in sockets.
		var count: int = maxi(pack["colors"].size(), 1)
		var socket: int = 13
		var tray_wide: int = count * socket + (count - 1) + 6
		var tray_x: int = (wide - tray_wide) / 2
		var tray_top: int = TALL - 20
		_block(tray_x, tray_top, tray_wide, 18, WindowLook.EDGE)
		_block(tray_x + 1, tray_top + 1, tray_wide - 2, 16, STEEL)
		_block(tray_x + 1, tray_top + 1, tray_wide - 2, 1, STEEL_LIGHT)
		for index: int in count:
			_block(tray_x + 3 + index * (socket + 1), tray_top + 3, socket, 13, SUNK)
		_draw_pips(Vector2(wide * U / 2.0, (tray_top + 3 + 6.5) * U), false)

	func _draw_name(box: Rect2) -> void:
		var font: Font = UiText.bold()
		var words: String = str(pack["name"])
		var baseline: float = box.position.y + (box.size.y + font.get_ascent(NAME_SIZE) - font.get_descent(NAME_SIZE)) / 2.0
		draw_string(font, Vector2(box.position.x, baseline + U), words, HORIZONTAL_ALIGNMENT_CENTER, box.size.x,
			NAME_SIZE, WindowLook.EDGE)
		draw_string(font, Vector2(box.position.x, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, box.size.x,
			NAME_SIZE, SpoilsScreen.TEXT)

	## The pips centered on [param middle] in a row, each on a round dark socket when
	## [param has_sockets], in the Rim's tray's sockets otherwise.
	func _draw_pips(middle: Vector2, has_sockets: bool) -> void:
		var colors: Array = pack["colors"]
		var step: float = PIP + 10 if has_sockets else 14 * U
		var left: float = middle.x - step * (colors.size() - 1) / 2.0
		for index: int in colors.size():
			var at: Vector2 = Vector2(left + step * index, middle.y)
			if has_sockets:
				draw_circle(at, PIP / 2.0 + 4, WindowLook.EDGE)
			draw_texture_rect(ManaSymbols.texture(str(colors[index])), Rect2(at - Vector2(PIP, PIP) / 2.0, Vector2(PIP, PIP)), false)
