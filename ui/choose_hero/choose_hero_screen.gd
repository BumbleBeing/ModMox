class_name ChooseHeroScreen
extends Control
## Choose your Hero (game glossary, milestone 22, signed off from prototypes/choose_your_hero):
## where a new run's Named Hero is chosen, after New Run on the main menu. One Steel Rim
## window, Dither Shaded, centered over the Menu Backdrop and titled "Choose your Hero". In its
## middle the Hero's Portrait at 9×, breathing and blinking, in the Measured rim (HeroRim): the
## Hero's name in a cut-out in its top, the five pips in its bottom in WUBRG order, the Hero
## Color's raised and lit and the others gray and sunk (all five lit for Urza, whose first
## offer of Packs favors no color), and an arrow's button (HeroRimArrow) set into each side. They step
## through the Heroes in Content's order (ContentHeroes.all()), wrapping, as the left and right
## keys do, and a step is a plain cut; the screen opens on the first, Elspeth. The pips only
## show. On the left, on a panel set into the window, the Satchel's three Armor Slots, empty in
## the demo; on the right, on a panel of its own, "Emblems" over "Starting Items", each
## underlined and half the rim's height, with room for three entries, a picture and a name,
## and reading "None" in muted gray while empty. Along the bottom, Back returns to the main
## menu, leaving any saved run as it is, and Begin Run (and Enter) begins a run with the Hero
## shown, from a Run Seed rolled afresh, and opens Choose your Packs (RunFlow.start(), game ADR
## 0124), the old save replaced only then. Esc opens the Pause Menu, whose Quit goes back as Back does
## (milestone 28).
##
## Opened on its own (the main menu's --choose-hero), --screenshot=/absolute/path.png saves a
## picture and quits.
## Later (milestone 33): the Custom Hero, and a Barred Armor Slot's red X.

const FLAG: String = "--choose-hero"

## The screen's words, agreed in milestone 22's design round.
const TITLE: String = "Choose your Hero"
const EMBLEMS: String = "Emblems"
const STARTING_ITEMS: String = "Starting Items"
const NONE: String = "None"
const BACK: String = "Back"
const BEGIN_RUN: String = "Begin Run"

## The Portrait is drawn this many screen pixels to each of its own, three to each of the rim's
## blocks, so the rim's opening is as many blocks across as the Portrait's pixels.
const PORTRAIT_SCALE: int = 9
const PORTRAIT_PIXELS: int = 32
## The Armor Slots' outlines are drawn three screen pixels to each of their own, as the
## Satchel's are.
const SLOT_SCALE: int = 3
const COLUMN_WIDTH: int = 300
const COLUMN_GAP: int = 40
const ROW_GAP: int = 16
const TITLE_SIZE: int = 36
const NAME_SIZE: int = 26
const HEADING_SIZE: int = 26
const ENTRY_SIZE: int = 22
const ENTRY_PICTURE: int = 32
const BUTTON_WIDTH: int = 220
## Inside a side column's panel.
const PANEL_PAD: int = 15
## The cards' own mana symbols, this many pixels square, set into the rim's sockets: a lit
## one a pixel proud of its socket, casting a shadow two pixels down, and the others two
## pixels sunk.
const PIP_SIDE: int = 32
const PIP_SHADOW: Color = Color(0, 0, 0, 0.55)
const TEXT: Color = SpoilsScreen.TEXT
const MUTED: Color = CreditsScreen.MUTED
## Behind the Portrait, in the rim's opening.
const BACKING: Color = Color("#111318")

## Whether the screen starts itself when it is ready. Tests begin it themselves.
var starts_itself: bool = true
## How the screen opens another scene. Tests replace it.
var navigate: Callable = func(scene: String) -> void: SceneFade.change_scene(get_tree(), scene)
## The Run Seed a run begun here takes: always rolled, since there is no Run Seed field.
## Tests replace it.
var roll_seed: Callable = func() -> int: return randi()

## Whether the screen has led elsewhere, so the main menu's --choose-hero does not open it again.
static var has_left: bool = false
## The Pause Menu over the screen, outside a run (milestone 28).
var run_pause: RunPause = null

var _heroes: Array[NamedHero] = []
var _hero: int = 0
var _look: HeroLook = null
var _rim: HeroRim = null
var _title: Label = null
var _headings: Array[Label] = []
var _portrait: BreathingPortrait = null
var _name: Label = null
var _pips: Array[TextureRect] = []
var _pip_shadows: Array[Control] = []
var _arrows: Array[HeroRimArrow] = []
var _slot_outlines: Array[TextureRect] = []
var _emblems: VBoxContainer = null
var _starting_items: VBoxContainer = null
var _back: Button = null
var _begin: Button = null
var _open_eyes: Texture2D = null
var _shut_eyes: Texture2D = null
var _breath: Breath = Breath.new()
var _blink: Blink = Blink.new(7, 0)
var _breath_values: BreathValues = null
var _gray: ShaderMaterial = null


func _ready() -> void:
	if not starts_itself:
		return
	begin()
	var picture: String = EncounterScreen.screenshot_path(OS.get_cmdline_user_args())
	if picture != "":
		# Still, so the picture shows the Portrait at rest.
		set_process(false)
	EncounterScreen.save_picture_and_quit(self, picture)


## Builds the screen on the first of [param heroes], or of the Heroes in Content when none
## are given.
func begin(heroes: Array[NamedHero] = []) -> void:
	_heroes = heroes if not heroes.is_empty() else ContentHeroes.all()
	_breath_values = BreathValues.load_from()
	_gray = _gray_material()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var backdrop: MenuBackdrop = MenuBackdrop.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var window: PanelContainer = PanelContainer.new()
	WindowLook.shade(window)
	center.add_child(window)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", ROW_GAP)
	window.add_child(column)
	_title = _text(TITLE, TITLE_SIZE, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(_title)
	var middle: HBoxContainer = HBoxContainer.new()
	middle.add_theme_constant_override("separation", COLUMN_GAP)
	column.add_child(middle)
	_rim = HeroRim.new(ceili(PORTRAIT_SCALE * PORTRAIT_PIXELS / float(HeroRim.U)))
	# The side columns are as tall as the rim's body, kept clear of what rises above it and
	# hangs below it.
	var body_top: int = HeroRim.RESERVE * HeroRim.U
	var body_tall: int = (_rim.height - HeroRim.RESERVE * 2) * HeroRim.U
	middle.add_child(_slots_column(body_top, body_tall))
	middle.add_child(_rim_holder())
	middle.add_child(_lists_column(body_top, body_tall))
	column.add_child(_button_row())
	_hero = 0
	_show_hero()
	# Over everything: Escape opens it, and its Quit goes back, as Back does (milestone 28).
	run_pause = RunPause.over(self, func(scene: String) -> void: navigate.call(scene),
		GameSettings.PATH if starts_itself else "")
	run_pause.quit = _go_back


## The Hero shown, whom Begin Run begins a run with.
func hero() -> NamedHero:
	return _heroes[_hero]


## Steps [param by] Heroes on, or back for a negative step, wrapping round.
func step(by: int) -> void:
	_hero = posmod(_hero + by, _heroes.size())
	_show_hero()


## Shows [param look] for the Hero shown: its name, Portrait, pips and lists.
func show_look(look: HeroLook) -> void:
	_look = look
	_open_eyes = look.portrait
	_shut_eyes = PlayerPanel.blink_of(look.portrait)
	_portrait.set_texture(_shut_eyes if _blink.is_shut() and _shut_eyes != null else _open_eyes)
	var key: String = BreathValues.key_of(_open_eyes)
	_breath = Breath.new(_breath_values.rate_of(key), _breath_values.intensity_of(key))
	_name.text = look.name
	for index: int in _pips.size():
		var is_lit: bool = look.lit_pips.has(HeroLook.PIPS[index])
		var pip: TextureRect = _pips[index]
		pip.material = null if is_lit else _gray
		pip.position = (pip.get_meta(&"rest") as Vector2) + Vector2(0, -1 if is_lit else 2)
		_pip_shadows[index].visible = is_lit
	_fill(_emblems, look.emblems)
	_fill(_starting_items, look.starting_items)


## The name in the rim's cut-out.
func shown_name() -> String:
	return _name.text


## The Portrait shown, with its eyes open.
func shown_portrait() -> Texture2D:
	return _open_eyes


## The letters of the pips lit, in WUBRG order.
func lit_pips() -> Array[String]:
	var lit: Array[String] = []
	for index: int in _pips.size():
		if _pips[index].material == null:
			lit.append(HeroLook.PIPS[index])
	return lit


## The outline each Armor Slot shows, Helm, Cuirass and Greaves.
func armor_slot_outlines() -> Array[Texture2D]:
	var outlines: Array[Texture2D] = []
	for outline: TextureRect in _slot_outlines:
		outlines.append(outline.texture)
	return outlines


## What the Emblems list reads, an entry's name to a line, or "None".
func emblem_texts() -> Array[String]:
	return _texts_of(_emblems)


## What the Starting Items list reads, an entry's name to a line, or "None".
func starting_item_texts() -> Array[String]:
	return _texts_of(_starting_items)


## The Emblems' list, each entry a row.
func emblem_list() -> VBoxContainer:
	return _emblems


## The Starting Items' list, each entry a row.
func starting_item_list() -> VBoxContainer:
	return _starting_items


## The rim's left arrow, or its right.
func arrow(is_left: bool) -> HeroRimArrow:
	return _arrows[0 if is_left else 1]


func back_button() -> Button:
	return _back


func begin_button() -> Button:
	return _begin


func title_text() -> String:
	return _title.text


## The two lists' headings, top to bottom.
func heading_texts() -> Array[String]:
	var texts: Array[String] = []
	for heading: Label in _headings:
		texts.append(heading.text)
	return texts


func _process(delta: float) -> void:
	if _portrait == null:
		return
	# A Hero being chosen breathes at rest, as at full life.
	_breath.advance(delta, 1, 1)
	_portrait.show_growth(_breath.growth())
	var was_shut: bool = _blink.is_shut()
	_blink.advance(delta)
	if _blink.is_shut() != was_shut and _shut_eyes != null:
		_portrait.set_texture(_shut_eyes if _blink.is_shut() else _open_eyes)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_LEFT:
			_arrows[0].flash()
			step(-1)
		KEY_RIGHT:
			_arrows[1].flash()
			step(1)
		KEY_ENTER, KEY_KP_ENTER:
			_begin_run()
		_:
			return
	get_viewport().set_input_as_handled()


func _show_hero() -> void:
	show_look(HeroLook.of(hero()))


## Back: the main menu, any saved run left as it was.
func _go_back() -> void:
	has_left = true
	navigate.call(Screens.MENU)


## Begin Run: a run with the Hero shown, from a Run Seed rolled afresh, in place of any saved.
func _begin_run() -> void:
	has_left = true
	navigate.call(Screens.scene(RunFlow.start(Run.begin(roll_seed.call(), hero()))))


## The Armor Slots, each an empty square set into the window showing its kind's outline.
func _slots_column(top: int, tall: int) -> Control:
	var side: int = 32 * SLOT_SCALE + SLOT_SCALE * 2
	var inside: Vector2 = _inside(tall)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.custom_minimum_size = inside
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation", floori((inside.y - side * 3) / 2.0))
	_slot_outlines.clear()
	for slot: Armor.Slot in [Armor.Slot.HELM, Armor.Slot.CUIRASS, Armor.Slot.GREAVES]:
		var tile: Panel = Panel.new()
		tile.custom_minimum_size = Vector2(side, side)
		tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_theme_stylebox_override("panel", _set_in_style())
		var outline: TextureRect = _picture(SatchelLook.slot_outline(slot))
		outline.position = Vector2(SLOT_SCALE, SLOT_SCALE)
		outline.size = Vector2(32 * SLOT_SCALE, 32 * SLOT_SCALE)
		tile.add_child(outline)
		_slot_outlines.append(outline)
		rows.add_child(tile)
	return _panel_in(rows, top)


## "Emblems" over "Starting Items", each half the column.
func _lists_column(top: int, tall: int) -> Control:
	var inside: Vector2 = _inside(tall)
	var halves: VBoxContainer = VBoxContainer.new()
	halves.custom_minimum_size = inside
	halves.add_theme_constant_override("separation", 0)
	_headings.clear()
	_emblems = _list_half(halves, EMBLEMS, floori(inside.y / 2.0))
	_starting_items = _list_half(halves, STARTING_ITEMS, int(inside.y) - floori(inside.y / 2.0))
	return _panel_in(halves, top)


## A heading, centered and underlined in the Steel Rim's steel, over its list, which stands
## centered under it as a block, its entries lined up on the left.
func _list_half(parent: Control, heading: String, tall: int) -> VBoxContainer:
	var half: VBoxContainer = VBoxContainer.new()
	half.custom_minimum_size = Vector2(0, tall)
	half.add_theme_constant_override("separation", 6)
	parent.add_child(half)
	var label: Label = _text(heading, HEADING_SIZE, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	half.add_child(label)
	_headings.append(label)
	var line: Control = Control.new()
	line.custom_minimum_size = Vector2(0, HeroRim.U * 2)
	line.draw.connect(func() -> void:
		line.draw_rect(Rect2(0, 0, line.size.x, HeroRim.U), WindowLook.STEEL)
		line.draw_rect(Rect2(0, HeroRim.U, line.size.x, HeroRim.U), WindowLook.EDGE))
	half.add_child(line)
	var entries: VBoxContainer = VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	entries.add_theme_constant_override("separation", 4)
	half.add_child(entries)
	return entries


## Fills [param list] with [param entries], a picture and a name to a row, or "None".
func _fill(list: VBoxContainer, entries: Array[HeroLook.Entry]) -> void:
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if entries.is_empty():
		list.add_child(_text(NONE, ENTRY_SIZE, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER))
		return
	for entry: HeroLook.Entry in entries:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var picture: TextureRect = _picture(entry.picture)
		picture.custom_minimum_size = Vector2(ENTRY_PICTURE, ENTRY_PICTURE)
		row.add_child(picture)
		var label: Label = _text(entry.name, ENTRY_SIZE, TEXT, false, HORIZONTAL_ALIGNMENT_LEFT)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)
		list.add_child(row)


## What [param list] reads, a row's name to a line.
func _texts_of(list: VBoxContainer) -> Array[String]:
	var texts: Array[String] = []
	for child: Node in list.get_children():
		var label: Label = child as Label
		if label == null:
			label = child.get_child(1) as Label
		texts.append(label.text)
	return texts


## The rim, with the Portrait in its opening, the name in its cut-out, the pips in their
## sockets and the arrows in their tabs.
func _rim_holder() -> Control:
	var box: Control = Control.new()
	box.custom_minimum_size = Vector2(_rim.width, _rim.height) * HeroRim.U
	var opening: Rect2 = _rim.px(_rim.opening_rect())
	var side: float = PORTRAIT_PIXELS * PORTRAIT_SCALE
	var backing: ColorRect = ColorRect.new()
	backing.color = BACKING
	backing.position = opening.position
	backing.size = opening.size
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(backing)
	_portrait = BreathingPortrait.new(Rect2(opening.position + (opening.size - Vector2(side, side)) / 2.0, Vector2(side, side)))
	box.add_child(_portrait)
	var painted: TextureRect = _picture(ImageTexture.create_from_image(_rim.paint()))
	painted.size = box.custom_minimum_size
	box.add_child(painted)
	# The name is centered on the cut-out's dark inside: below its top edge, and above its
	# bottom edge and the band of light inside that.
	var slot: Rect2 = _rim.px(_rim.slot_rect())
	_name = _text("", NAME_SIZE, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.position = slot.position + Vector2(0, HeroRim.U)
	_name.size = slot.size - Vector2(0, HeroRim.U * 3)
	_name.add_theme_color_override("font_shadow_color", WindowLook.EDGE)
	_name.add_theme_constant_override("shadow_offset_x", 0)
	_name.add_theme_constant_override("shadow_offset_y", HeroRim.U)
	box.add_child(_name)
	_pips.clear()
	_pip_shadows.clear()
	for index: int in HeroLook.PIPS.size():
		var socket: Rect2 = _rim.px(_rim.socket_rect(index))
		var rest: Vector2 = (socket.get_center() - Vector2(PIP_SIDE, PIP_SIDE) / 2.0).round()
		var shadow: Control = Control.new()
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shadow.position = rest + Vector2(0, 2)
		shadow.size = Vector2(PIP_SIDE, PIP_SIDE)
		shadow.draw.connect(func() -> void: shadow.draw_circle(shadow.size / 2.0, PIP_SIDE / 2.0, PIP_SHADOW))
		box.add_child(shadow)
		_pip_shadows.append(shadow)
		var pip: TextureRect = TextureRect.new()
		pip.texture = ManaSymbols.texture(HeroLook.PIPS[index])
		pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pip.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.size = Vector2(PIP_SIDE, PIP_SIDE)
		pip.set_meta(&"rest", rest)
		box.add_child(pip)
		_pips.append(pip)
	_arrows.clear()
	for is_left: bool in [true, false]:
		var arrow_button: HeroRimArrow = HeroRimArrow.new(is_left, _rim.px(_rim.button_rect(is_left)))
		arrow_button.pressed.connect(step.bind(-1 if is_left else 1))
		box.add_child(arrow_button)
		_arrows.append(arrow_button)
	return box


func _button_row() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	_back = _button(BACK, _go_back)
	row.add_child(_back)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_begin = _button(BEGIN_RUN, _begin_run)
	row.add_child(_begin)
	return row


func _button(words: String, on_press: Callable) -> Button:
	var made: Button = MainMenu.menu_button(words)
	made.custom_minimum_size.x = BUTTON_WIDTH
	made.focus_mode = Control.FOCUS_NONE
	made.pressed.connect(on_press)
	return made


## The room a side column's contents have: the column, less its panel's edge and padding.
func _inside(tall: int) -> Vector2:
	var taken: int = (PANEL_PAD + HeroRim.U) * 2
	return Vector2(COLUMN_WIDTH - taken, tall - taken)


## [param inner] on a panel set into the window, kept clear of the rim's reserve above and
## below, so the column is as tall as the rim's body.
func _panel_in(inner: Control, top: int) -> MarginContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_bottom", top)
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = WindowLook.FILL.darkened(0.3)
	style.set_border_width_all(HeroRim.U)
	style.border_color = WindowLook.EDGE
	style.set_content_margin_all(PANEL_PAD + HeroRim.U)
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(inner)
	margin.add_child(panel)
	return margin


## A square sunk into the window: the rim's recess, edged in near-black.
func _set_in_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = HeroRim.RECESS
	style.set_border_width_all(HeroRim.U)
	style.border_color = WindowLook.EDGE
	return style


func _picture(texture: Texture2D) -> TextureRect:
	var made: TextureRect = TextureRect.new()
	made.texture = texture
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_SCALE
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


func _text(words: String, font_size: int, color: Color, is_bold: bool, align: HorizontalAlignment) -> Label:
	var label: Label = Label.new()
	label.text = words
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if is_bold:
		label.add_theme_font_override("font", UiText.bold())
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## What grays an unlit pip: the symbol's own light and dark, at half their brightness.
static func _gray_material() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """shader_type canvas_item;
void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	float gray = dot(seen.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(gray * 0.5), seen.a);
}
"""
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = shader
	return made
