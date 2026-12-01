extends Control
## PROTOTYPE (milestone 22, Choose your Hero), step 3: the still layout, on the user's picks
## from step 1's: the Measured rim, the Portrait at 9×, the side columns on panels and the
## window centered. Step 2 thickened the rim's frame and brackets and hung the crest turned
## over under the pips' tray; step 3 made each arrow a button of the game's steel, set into a
## socket in a wider tab, that answers the cursor and the click. It answers "how should Choose
## your Hero look?", and nothing else: no run is begun, nothing is saved, and the demo's six
## Named Heroes are made in this file. Back and Begin Run only say on the console what they
## would do. Throwaway: it stays here until milestone 22's port, which is test-first in ui/,
## then goes to a throwaway branch, prototype/choose-your-hero, and is deleted.
##
## The layout, as the user gave it in the design round: one Steel Rim window, Dither Shaded,
## centered over the Menu Backdrop, titled "Choose your Hero". In its middle, raised, the
## Hero's Portrait at 9×, breathing and blinking, in a rim of the Steel Rim's steel: the
## Hero's name in a cut-out in its top, the five pips set into its bottom in WUBRG order, the
## Hero Color's lit and the others grayed and sunk (all five lit for Urza), and an arrow's
## button set into each side. On the left the Satchel's three Armor Slots, empty; on the right
## "Emblems" over "Starting Items", each underlined, each half the rim's height, reading
## "None"; each side on a panel set into the window. Along the bottom, Back and Begin Run.
## The rim is drawn in blocks of three screen pixels, as the Steel Rim's bands are; at 9× the
## Portrait's pixels fall on the same grid. The pips are the cards' own mana symbols, set into
## its sockets: pixel symbols drawn in the rim's blocks were tried and turned down. Each side
## column is centered in its own width, the headings centered over their lines and each list
## centered under its heading as a block, so the two sides balance round the rim.
##
## godot --path . res://prototypes/choose_your_hero/choose_your_hero.tscn
##
## Keys (the legend at the bottom left says what is on):
##   Left and Right, or the rim's arrows: the Hero, Elspeth, Jace, Liliana, Koth, Nissa, Urza.
##     A key shows its arrow's button pressed for a moment.
##   E: three made-up Emblems and three made-up Starting Items, to show their room.
##   G: the side columns on panels set into the window (picked), or straight on it.
##   P: the window centered on the screen (picked), or on the parapet as the main menu's is.
##   Enter and Esc: Begin Run and Back, which only print; close the window to quit.
## For a picture: --shot=/absolute/path.png [--after=1.5] [--hero=koth] [--entries]
##   [--no-panels] [--parapet] [--arrow=hover|held] (the right arrow's button, posed); add
##   --resolution 1920x1080 before -- for the picture at full size.

## The demo's six Named Heroes, in the order the arrows step through them.
const HEROES: Array[Dictionary] = [
	{"name": "Elspeth", "color": "w", "portrait": "elspeth_suns_champion"},
	{"name": "Jace", "color": "u", "portrait": "jace_wielder_of_mysteries"},
	{"name": "Liliana", "color": "b", "portrait": "liliana_death_wielder"},
	{"name": "Koth", "color": "r", "portrait": "koth_of_the_hammer"},
	{"name": "Nissa", "color": "g", "portrait": "nissa_natures_artisan"},
	{"name": "Urza", "color": "", "portrait": "urza_academy_headmaster"},
]
const PORTRAIT: String = "res://ui/sprites/portraits/%s.png"
const BLINK: String = "res://ui/sprites/portraits/%s_blink.png"
## The pips, in WUBRG order.
const COLORS: Array[String] = ["w", "u", "b", "r", "g"]

## The screen's words, as agreed in the design round.
const TITLE: String = "Choose your Hero"
const EMBLEMS: String = "Emblems"
const STARTING_ITEMS: String = "Starting Items"
const NONE: String = "None"
const BACK: String = "Back"
const BEGIN_RUN: String = "Begin Run"

## Made-up entries for E, each [its name, its picture]: Armor Emblems are drawn with their
## Armor Icons (game ADR 0112).
const SAMPLE_EMBLEMS: Array[Array] = [
	["Cindercast Helm", "res://ui/sprites/armor/cindercast_helm.png"],
	["Gravewatch Helm", "res://ui/sprites/armor/gravewatch_helm.png"],
	["Lionsguard Helm", "res://ui/sprites/armor/lionsguard_helm.png"],
]
const SAMPLE_ITEMS: Array[Array] = [
	["Big Gulp", "res://ui/sprites/potions/big_gulp.png"],
	["Seer's Cuirass", "res://ui/sprites/armor/seers_cuirass.png"],
	["Fogbrew", "res://ui/sprites/potions/fogbrew.png"],
]

const COLUMN_WIDTH: int = 300
const COLUMN_GAP: int = 40
const ROW_GAP: int = 16
const TITLE_SIZE: int = 36
const NAME_SIZE: int = 26
const HEADING_SIZE: int = 26
const ENTRY_SIZE: int = 22
const LEGEND_SIZE: int = 18
const ENTRY_PICTURE: int = 32
const BUTTON_WIDTH: int = 220
## Inside a side column's panel, under G.
const PANEL_PAD: int = 15
## The Portrait is drawn this many screen pixels to each of its own, three to each of the rim's
## blocks, so the rim's opening is as many blocks across as the Portrait's pixels.
const PORTRAIT_SCALE: int = 9
## The Armor Slots' icons are drawn three screen pixels to each of their own, as the Satchel's.
const SLOT_SCALE: int = 3
const PIP_SIDE: int = 32
const TEXT: Color = SpoilsScreen.TEXT
const MUTED: Color = CreditsScreen.MUTED
## Behind the Portrait, in the rim's opening.
const BACKING: Color = Color("#111318")

var _hero: int = 0
var _has_entries: bool = false
var _is_centered: bool = true
var _has_panels: bool = true
var _shot: String = ""
var _after: float = 1.5
var _clock: float = 0.0
## The right arrow's pose for a picture: "", "hover" or "held".
var _arrow_pose: String = ""

var _placer: VBoxContainer = null
var _spacer: Control = null
var _window: PanelContainer = null
var _middle: HBoxContainer = null
var _portrait: BreathingPortrait = null
var _name: Label = null
var _pips: Array[TextureRect] = []
var _pip_shadows: Array[Control] = []
## The left arrow's button, then the right's.
var _arrows: Array[RimArrow] = []
var _emblems: VBoxContainer = null
var _items: VBoxContainer = null
var _legend: Label = null
var _open_eyes: Texture2D = null
var _shut_eyes: Texture2D = null
var _breath: Breath = Breath.new()
var _blink: Blink = Blink.new(7, 0)
var _breath_values: BreathValues = BreathValues.load_from()
var _gray: ShaderMaterial = null


func _ready() -> void:
	_read_arguments()
	if _shot != "":
		# A picture is drawn at 1920 x 1080, whatever the window: the screen is drawn at that
		# size and only then scaled to the window.
		get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var backdrop: MenuBackdrop = MenuBackdrop.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	_gray = _gray_material()
	_placer = VBoxContainer.new()
	_placer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_placer.add_theme_constant_override("separation", 0)
	_placer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_placer)
	_spacer = Control.new()
	_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placer.add_child(_spacer)
	_window = PanelContainer.new()
	_window.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	WindowLook.shade(_window)
	_placer.add_child(_window)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", ROW_GAP)
	_window.add_child(column)
	column.add_child(_text(TITLE, TITLE_SIZE, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER))
	_middle = HBoxContainer.new()
	_middle.add_theme_constant_override("separation", COLUMN_GAP)
	column.add_child(_middle)
	column.add_child(_button_row())
	_legend = _text("", LEGEND_SIZE, MUTED, false, HORIZONTAL_ALIGNMENT_LEFT)
	add_child(_legend)
	_legend.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	_build_middle()
	_place_window()
	resized.connect(_place_window)


func _process(delta: float) -> void:
	_breath.advance(delta, 20, 20)
	_portrait.show_growth(_breath.growth())
	var was_shut: bool = _blink.is_shut()
	_blink.advance(delta)
	if _blink.is_shut() != was_shut:
		_portrait.set_texture(_shut_eyes if _blink.is_shut() else _open_eyes)
	if _shot != "":
		_clock += delta
		if _clock >= _after:
			_take_shot()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_LEFT:
			_arrows[0].flash()
			_step(-1)
		KEY_RIGHT:
			_arrows[1].flash()
			_step(1)
		KEY_E:
			_has_entries = not _has_entries
			_fill_lists()
			_write_legend()
		KEY_G:
			_has_panels = not _has_panels
			_build_middle()
		KEY_P:
			_is_centered = not _is_centered
			_place_window()
			_write_legend()
		KEY_ENTER, KEY_KP_ENTER:
			_begin()
		KEY_ESCAPE:
			_back()


func _read_arguments() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shot="):
			_shot = argument.trim_prefix("--shot=")
		elif argument.begins_with("--after="):
			_after = float(argument.trim_prefix("--after="))
		elif argument.begins_with("--arrow="):
			_arrow_pose = argument.trim_prefix("--arrow=")
		elif argument.begins_with("--hero="):
			var wanted: String = argument.trim_prefix("--hero=").to_lower()
			for index: int in HEROES.size():
				if str(HEROES[index]["name"]).to_lower() == wanted:
					_hero = index
		elif argument == "--entries":
			_has_entries = true
		elif argument == "--parapet":
			_is_centered = false
		elif argument == "--no-panels":
			_has_panels = false


## On the parapet, the window's top on the Menu Backdrop's parapet as the main menu's is, or
## centered on the screen.
func _place_window() -> void:
	_spacer.custom_minimum_size.y = 0.0 if _is_centered else roundf(MenuBackdrop.parapet_y(size.y))
	_placer.alignment = BoxContainer.ALIGNMENT_CENTER if _is_centered else BoxContainer.ALIGNMENT_BEGIN
	_write_legend()


## The window's middle row, built anew whenever the panels change: the
## Armor Slots, the rim and the two lists, the columns as tall as the rim's body.
func _build_middle() -> void:
	for child: Node in _middle.get_children():
		_middle.remove_child(child)
		child.queue_free()
	var rim: Rim = Rim.new(ceili(PORTRAIT_SCALE * 32.0 / Rim.U))
	var body_top: int = Rim.RESERVE * Rim.U
	var body_tall: int = (rim.height - Rim.RESERVE * 2) * Rim.U
	_middle.add_child(_slots_column(body_top, body_tall))
	_middle.add_child(_rim_holder(rim))
	_middle.add_child(_lists_column(body_top, body_tall))
	_show_hero()


func _slots_column(top: int, tall: int) -> Control:
	var side: int = 32 * SLOT_SCALE + SLOT_SCALE * 2
	var inside: Vector2 = _inside(tall)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.custom_minimum_size = inside
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation", floori((inside.y - side * 3) / 2.0))
	for slot: Armor.Slot in Armor.Slot.values():
		rows.add_child(_slot_tile(slot, side))
	return _margined(rows, top)


## An empty Armor Slot: the faint outline of its kind on a square set into the window.
func _slot_tile(slot: Armor.Slot, side: int) -> Control:
	var tile: Panel = Panel.new()
	tile.custom_minimum_size = Vector2(side, side)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", _set_in_style())
	var picture: TextureRect = _picture(SatchelLook.slot_outline(slot))
	picture.position = Vector2(SLOT_SCALE, SLOT_SCALE)
	picture.size = Vector2(32 * SLOT_SCALE, 32 * SLOT_SCALE)
	tile.add_child(picture)
	return tile


func _lists_column(top: int, tall: int) -> Control:
	var inside: Vector2 = _inside(tall)
	var halves: VBoxContainer = VBoxContainer.new()
	halves.custom_minimum_size = inside
	halves.add_theme_constant_override("separation", 0)
	_emblems = _list_half(halves, EMBLEMS, floori(inside.y / 2.0))
	_items = _list_half(halves, STARTING_ITEMS, int(inside.y) - floori(inside.y / 2.0))
	_fill_lists()
	return _margined(halves, top)


## A heading, underlined in the Steel Rim's steel, over the list under it.
func _list_half(parent: Control, heading: String, tall: int) -> VBoxContainer:
	var half: VBoxContainer = VBoxContainer.new()
	half.custom_minimum_size = Vector2(0, tall)
	half.add_theme_constant_override("separation", 6)
	parent.add_child(half)
	half.add_child(_text(heading, HEADING_SIZE, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER))
	var line: Control = Control.new()
	line.custom_minimum_size = Vector2(0, Rim.U * 2)
	line.draw.connect(func() -> void:
		line.draw_rect(Rect2(0, 0, line.size.x, Rim.U), WindowLook.STEEL)
		line.draw_rect(Rect2(0, Rim.U, line.size.x, Rim.U), WindowLook.EDGE))
	half.add_child(line)
	# The list stands centered under its heading as a block, its entries lined up on the left.
	var entries: VBoxContainer = VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	entries.add_theme_constant_override("separation", 4)
	half.add_child(entries)
	return entries


func _fill_lists() -> void:
	var none: Array[Array] = []
	_fill(_emblems, SAMPLE_EMBLEMS if _has_entries else none)
	_fill(_items, SAMPLE_ITEMS if _has_entries else none)


func _fill(list: VBoxContainer, entries: Array[Array]) -> void:
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if entries.is_empty():
		list.add_child(_text(NONE, ENTRY_SIZE, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER))
		return
	for entry: Array in entries:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var picture: TextureRect = _picture(load(str(entry[1])) as Texture2D)
		picture.custom_minimum_size = Vector2(ENTRY_PICTURE, ENTRY_PICTURE)
		row.add_child(picture)
		var label: Label = _text(str(entry[0]), ENTRY_SIZE, TEXT, false, HORIZONTAL_ALIGNMENT_LEFT)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)
		list.add_child(row)


## The rim, with the Portrait in its opening, the name in its cut-out, the pips in their
## sockets and the arrows in their tabs.
func _rim_holder(rim: Rim) -> Control:
	var box: Control = Control.new()
	box.custom_minimum_size = Vector2(rim.width, rim.height) * Rim.U
	var opening: Rect2 = rim.px(rim.opening_rect())
	var side: float = 32.0 * PORTRAIT_SCALE
	var backing: ColorRect = ColorRect.new()
	backing.color = BACKING
	backing.position = opening.position
	backing.size = opening.size
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(backing)
	_portrait = BreathingPortrait.new(Rect2(opening.position + (opening.size - Vector2(side, side)) / 2.0, Vector2(side, side)))
	box.add_child(_portrait)
	var picture: TextureRect = _picture(ImageTexture.create_from_image(rim.paint()))
	picture.size = box.custom_minimum_size
	box.add_child(picture)
	# The name is centered on the cut-out's dark inside: below its top edge, and above its
	# bottom edge and the band of light inside that.
	var slot: Rect2 = rim.px(rim.slot_rect())
	_name = _text("", NAME_SIZE, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.position = slot.position + Vector2(0, Rim.U)
	_name.size = slot.size - Vector2(0, Rim.U * 3)
	_name.add_theme_color_override("font_shadow_color", WindowLook.EDGE)
	_name.add_theme_constant_override("shadow_offset_x", 0)
	_name.add_theme_constant_override("shadow_offset_y", 3)
	box.add_child(_name)
	_pips.clear()
	_pip_shadows.clear()
	for index: int in COLORS.size():
		var socket: Rect2 = rim.px(rim.socket_rect(index))
		var rest: Vector2 = (socket.get_center() - Vector2(PIP_SIDE, PIP_SIDE) / 2.0).round()
		var shadow: Control = Control.new()
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shadow.position = rest + Vector2(0, 2)
		shadow.size = Vector2(PIP_SIDE, PIP_SIDE)
		shadow.draw.connect(func() -> void:
			shadow.draw_circle(shadow.size / 2.0, PIP_SIDE / 2.0, Color(0, 0, 0, 0.55)))
		box.add_child(shadow)
		_pip_shadows.append(shadow)
		var pip: TextureRect = TextureRect.new()
		pip.texture = ManaSymbols.texture(COLORS[index])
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
		var arrow: RimArrow = RimArrow.new(is_left, rim.px(rim.button_rect(is_left)))
		arrow.pressed.connect(_step.bind(-1 if is_left else 1))
		box.add_child(arrow)
		_arrows.append(arrow)
	if _arrow_pose != "":
		_arrows[1].pose(true, _arrow_pose == "held")
	return box


func _button_row() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(_button(BACK, _back))
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(_button(BEGIN_RUN, _begin))
	return row


func _button(words: String, on_press: Callable) -> Button:
	var made: Button = MainMenu.menu_button(words)
	made.custom_minimum_size.x = BUTTON_WIDTH
	made.focus_mode = Control.FOCUS_NONE
	made.pressed.connect(on_press)
	return made


func _step(by: int) -> void:
	_hero = posmod(_hero + by, HEROES.size())
	_show_hero()


func _show_hero() -> void:
	var hero: Dictionary = HEROES[_hero]
	_open_eyes = load(PORTRAIT % hero["portrait"]) as Texture2D
	_shut_eyes = load(BLINK % hero["portrait"]) as Texture2D
	_portrait.set_texture(_shut_eyes if _blink.is_shut() else _open_eyes)
	var key: String = BreathValues.key_of(_open_eyes)
	_breath = Breath.new(_breath_values.rate_of(key), _breath_values.intensity_of(key))
	_name.text = str(hero["name"])
	var color: String = str(hero["color"])
	for index: int in _pips.size():
		var is_lit: bool = color == "" or COLORS[index] == color
		var pip: TextureRect = _pips[index]
		pip.material = null if is_lit else _gray
		# A lit pip stands a little proud of its socket; the others sink into theirs.
		pip.position = (pip.get_meta(&"rest") as Vector2) + Vector2(0, -1 if is_lit else 2)
		_pip_shadows[index].visible = is_lit
	_write_legend()


func _back() -> void:
	print("Back: would return to the main menu.")


func _begin() -> void:
	print("Begin Run: would deal %s's Collection and open the Stage Intro." % HEROES[_hero]["name"])


func _write_legend() -> void:
	if _legend == null:
		return
	_legend.text = "Prototype    ←/→ Hero: %s    E Entries: %s    G Side panels: %s    P Window: %s" % [
		HEROES[_hero]["name"], "shown" if _has_entries else "none",
		"on" if _has_panels else "off", "centered" if _is_centered else "on the parapet"]


func _take_shot() -> void:
	var path: String = _shot
	_shot = ""
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


## The room a side column's contents have: the column, less its panel's edge and padding
## when it has one.
func _inside(tall: int) -> Vector2:
	var taken: int = (PANEL_PAD + Rim.U) * 2 if _has_panels else 0
	return Vector2(COLUMN_WIDTH - taken, tall - taken)


## [param inner] kept clear of the rim's reserve above and below, so a side column is as
## tall as the rim's body; on a panel set into the window, under G.
func _margined(inner: Control, top: int) -> MarginContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_bottom", top)
	if not _has_panels:
		margin.add_child(inner)
		return margin
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = WindowLook.FILL.darkened(0.3)
	style.set_border_width_all(Rim.U)
	style.border_color = WindowLook.EDGE
	style.set_content_margin_all(PANEL_PAD + Rim.U)
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(inner)
	margin.add_child(panel)
	return margin


func _set_in_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Rim.RECESS
	style.set_border_width_all(Rim.U)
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


func _gray_material() -> ShaderMaterial:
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


## The rim, painted one block to a pixel and drawn three screen pixels to a block, as the
## Steel Rim's bands are. Its body is the frame round the opening, with the plaque that holds
## the name's cut-out rising from its top, the tray that holds the pips' sockets hanging from
## its bottom, and a tab standing out from each side with a socket for its arrow's button.
## Riveted brackets cover the frame's corners, a stepped crest stands on the plaque, and the
## crest turned over hangs from the tray. Raised parts are edged in the Steel Rim's near-black
## and lit from the top left; cut-outs and sockets are sunk. RESERVE blocks are kept clear
## above and below the frame for the crest and its mirror, and FLANK blocks at each side for
## the tabs.
class Rim extends RefCounted:
	const U: int = 3
	const RESERVE: int = 8
	const FLANK: int = 11
	const SIDE: int = 9
	const BAR: int = 9
	const RISE: int = 12
	const TRAY_DROP: int = 11
	const PLAQUE_WIDE: int = 64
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

	var opening: int
	var width: int
	var height: int
	var _canvas: PackedColorArray = PackedColorArray()

	func _init(opening_blocks: int) -> void:
		opening = opening_blocks
		width = FLANK * 2 + SIDE * 2 + opening
		height = RESERVE * 2 + RISE + BAR * 2 + TRAY_DROP + opening

	## [param rect], in blocks, in screen pixels.
	func px(rect: Rect2i) -> Rect2:
		return Rect2(Vector2(rect.position * U), Vector2(rect.size * U))

	func opening_rect() -> Rect2i:
		return Rect2i(FLANK + SIDE, RESERVE + RISE + BAR, opening, opening)

	func frame_rect() -> Rect2i:
		return Rect2i(FLANK, RESERVE + RISE, SIDE * 2 + opening, BAR * 2 + opening)

	func plaque_rect() -> Rect2i:
		return Rect2i(_centered(PLAQUE_WIDE), RESERVE, PLAQUE_WIDE, RISE + BAR)

	func slot_rect() -> Rect2i:
		var plaque: Rect2i = plaque_rect()
		return Rect2i(plaque.position.x + SLOT_INSET, plaque.position.y + SLOT_TOP, PLAQUE_WIDE - SLOT_INSET * 2, SLOT_TALL)

	func tray_rect() -> Rect2i:
		return Rect2i(_centered(TRAY_WIDE), opening_rect().end.y, TRAY_WIDE, BAR + TRAY_DROP)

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

	func tab_rect(is_left: bool) -> Rect2i:
		var socket: Rect2i = button_socket_rect(is_left)
		return Rect2i(0 if is_left else width - FLANK - 2, socket.position.y - TAB_PAD, FLANK + 2, socket.size.y + TAB_PAD * 2)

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


## One of the rim's arrows: a button of the game's steel (SteelFrame, game ADR 0066), in the
## Back and Begin Run buttons' color, set into its tab's socket, with a triangle of the rim's
## blocks on its face. Under the cursor its face lightens, eased in and out as every button's
## is (HoverEase), and its triangle turns white; held down it sits down on its lip, the
## triangle with it, and steps on release, as every button does. Its key shows it held for a
## moment, so a step by key answers on the button too.
class RimArrow extends Control:
	signal pressed

	const SHAPE: Array[String] = ["...#", "..##", ".###", "####", ".###", "..##", "...#"]
	const MARK: Color = Color("#c4cad3")
	const LIT: Color = Color.WHITE
	## How long a key shows the button held.
	const FLASH: float = 0.12

	var _points_left: bool
	var _is_hovered: bool = false
	var _is_down: bool = false
	var _flash: float = 0.0
	var _glow: Panel = null
	var _mark: Control = null

	func _init(points_left: bool, area: Rect2) -> void:
		_points_left = points_left
		position = area.position
		size = area.size
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		# What lightens the face under the cursor, as a steel-framed button's layer does.
		_glow = Panel.new()
		_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glow.size = size
		_glow.modulate.a = 0.0
		_glow.add_theme_stylebox_override("panel", SteelFrame.hover_plate(int(size.y)))
		add_child(_glow)
		_mark = Control.new()
		_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mark.size = size
		_mark.draw.connect(_draw_mark)
		add_child(_mark)
		set_process(false)

	## Shows the button held for a moment, as when its key steps.
	func flash() -> void:
		_flash = FLASH
		set_process(true)
		_show()

	## Holds the button under the cursor, and down when [param is_held], for a picture.
	func pose(is_hovered: bool, is_held: bool) -> void:
		_is_hovered = is_hovered
		_is_down = is_held
		_glow.modulate.a = 1.0 if is_hovered and not is_held else 0.0
		_show()

	func _process(delta: float) -> void:
		_flash -= delta
		if _flash <= 0.0:
			_flash = 0.0
			set_process(false)
			_show()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_ENTER:
			_is_hovered = true
			_ease_glow(1.0)
			_show()
		elif what == NOTIFICATION_MOUSE_EXIT:
			_is_hovered = false
			_is_down = false
			_ease_glow(0.0)
			_show()

	func _gui_input(event: InputEvent) -> void:
		var press: InputEventMouseButton = event as InputEventMouseButton
		if press == null or press.button_index != MOUSE_BUTTON_LEFT:
			return
		accept_event()
		if press.pressed:
			_is_down = true
			# Held, the face shows no hover, as HoverEase puts a button's out.
			_glow.modulate.a = 0.0
		elif _is_down:
			_is_down = false
			_ease_glow(1.0)
			pressed.emit()
		_show()

	func _is_held() -> bool:
		return _is_down or _flash > 0.0

	func _show() -> void:
		queue_redraw()
		_mark.queue_redraw()

	func _ease_glow(to: float) -> void:
		var tween: Tween = _glow.create_tween()
		tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(_glow, "modulate:a", to, HoverEase.TIME)

	func _draw() -> void:
		var state: String = "pressed" if _is_held() else "normal"
		draw_style_box(SteelFrame.plate(SpoilsScreen.BUTTON_FILL, state, int(size.y)), Rect2(Vector2.ZERO, size))

	## The triangle, centered on the face above the lip, and as much lower as the face is
	## while the button is held. Each block casts a block of near-black under it.
	func _draw_mark() -> void:
		var block: float = Rim.U
		var drop: float = DitherShading.LIP - DitherShading.PRESSED_LIP if _is_held() else 0
		var face: float = size.y - DitherShading.LIP
		var corner: Vector2 = Vector2((size.x - 4 * block) / 2.0, (face - SHAPE.size() * block) / 2.0 + drop).round()
		var fill: Color = LIT if _is_hovered or _flash > 0.0 else MARK
		for is_shadow: bool in [true, false]:
			for row: int in SHAPE.size():
				for column: int in SHAPE[row].length():
					if SHAPE[row][column] != "#":
						continue
					var x: int = column if _points_left else 3 - column
					var at: Vector2 = corner + Vector2(x, row) * block
					if is_shadow:
						_mark.draw_rect(Rect2(at + Vector2(0, block), Vector2(block, block)), Rim.EDGE)
					else:
						_mark.draw_rect(Rect2(at, Vector2(block, block)), fill)
