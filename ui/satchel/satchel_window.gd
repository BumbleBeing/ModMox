class_name SatchelWindow
extends Control
## The Satchel (game glossary; milestone 24, signed off as prototypes/satchel/): where the Hero
## keeps the Items they hold between encounters, as a window over whatever opened it, which it
## dims. Everything under it, the Run Bar included, takes no clicks while it is open, and a
## click on the dimmed ground or on Close closes it; no key does. It always opens on the Armor
## page, and eases in and out as the encounter's windows do (Pacing.EASE_SECONDS, at the Game
## Speed), without rising into place.
##
## Its three pages, Armor, Mods and Potions, list one entry for each kind of Item held
## (SatchelEntries). Down the left stand the Hero's Portrait, their name and the three Armor
## Slots. A click on an Armor's entry puts it on, in place of whatever was Worn in its slot,
## and a click on a Worn Armor's entry, or on it in its Armor Slot, takes it off, the page
## staying scrolled where it was. A right-click on a Worn Armor in its Armor Slot opens the
## Armor page, glides the list to its entry and lights it for a moment. Entries on the other
## pages take no clicks. Nothing is dragged and nothing is confirmed, since nothing is final
## but a Mod applied.
##
## A Mod's entry has an "Apply" button (ADR 0029, amended on 2026-12-07), left of its sell
## button at a shop, gray with a tooltip while no card can take the Mod, and gray at a Chaos Node
## until its Dilemma is answered (ADR 0110). It opens the
## Collection Window over the Satchel on the cards the Mod could go on; a Mod applied there
## uses one copy up, its count dropping or its entry going with the last, and the window closes
## back to the page as it was scrolled. A Mod's cog turns while the cursor is over its entry and
## stops where it is when the cursor leaves. While that window is open, close() closes it and
## leaves the Satchel open, so that Escape closes one and then the other.
## The run is changed only through what it holds (HeldArmor), which logs each change, and
## through the Run itself for a sale.
##
## Opened at a shop, each entry the shop buys has a sell button at its right, "Sell" with the
## coin and what the shop pays: either shop buys every Item but a Unique Mod (ADR 0070; a Store bought no Mod
## until the change after milestone 29). The first click turns it into "Confirm", the cursor leaving turns it back, and the
## second click sells one of the Item: its count drops, or its entry goes with the last of it,
## and the last of a Worn Armor sold leaves its Armor Slot empty. A click on a sell button
## never puts an Armor on or takes it off. Opened from the Run Bar, no entry has one.
##
## Barred Armor Slots wait for Statuses (milestone 33).

## Closed, by Close or by a click on the dimmed ground.
signal closed
## An Item was sold to the shop it is open at, and the gold changed.
signal sold
## A held Mod was applied to [param card], for good.
signal mod_applied(card: DeckbuilderCard)

## Opens the Stage Map of a debug run with the Satchel open (S15), with --run-seed=N,
## --stage=red and --tier=N as --stage-map takes them, and --screenshot=.
const FLAG: String = "--satchel"
## With it, opens the Mods page, and the Collection Window for the held Mod of this name:
## --apply=Violent. With no name, --apply=, the Mods page alone.
const APPLY_FLAG: String = "--apply="
const Page := SatchelEntries.Page
const TITLE: String = "Satchel"
const CLOSE: String = "Close"
const SELL: String = "Sell"
const CONFIRM: String = "Confirm"
const APPLY: String = "Apply"
## What a Mod's Apply button says, as its tooltip, while no card can take the Mod.
const NO_CANDIDATES: String = "None of your cards can take this Mod."
## The meta that marks a sell button or an Apply button, which takes its own clicks on an entry
## that takes none.
const _TAKES_CLICKS: StringName = &"takes_clicks"

## How many frames a picture taken with APPLY_FLAG waits for, so that the Collection Window's
## faces, made a few each frame, are there to be seen.
const APPLY_PICTURE_FRAMES: int = 45

## How long it eases in and out, glides to an entry shown from its Armor Slot and keeps that
## entry lit: none until use_pace() gives the Game Speed's, so a test sees everything at once.
var ease_seconds: float = 0.0
var glide_seconds: float = 0.0
var light_seconds: float = 0.0
## The Deck being built, when the Satchel is open over the deckbuilder, whose cards the
## Collection Window marks; null anywhere else.
var working_deck: WorkingDeck = null

var _run: Run = null
## Whether it is open at a shop, which buys from it, and not from the Run Bar.
var _is_at_shop: bool = false
var _page: Page = Page.ARMOR
## The dimmed ground and the window, while it is open; null while it is closed.
var _screen: Control = null
var _window: Panel = null
var _worn_column: Control = null
var _page_panel: Control = null
var _tab_nodes: Array[Control] = []
var _tabs: Dictionary[Page, Button] = {}
var _close: Button = null
var _scroll: ScrollContainer = null
var _empty: Label = null
var _hero_name: Label = null
var _hero_portrait: TextureRect = null
## What the open page lists, and the nodes drawn for each entry, by its name.
var _entries: Array[SatchelEntry] = []
var _entry_nodes: Dictionary[String, PanelContainer] = {}
var _pictures: Dictionary[String, Control] = {}
var _stars: Dictionary[String, Control] = {}
var _texts: Dictionary[String, Array] = {}
## Each entry's title and sell button, by its name, on the page that is open.
var _titles: Dictionary[String, Label] = {}
var _sell_buttons: Dictionary[String, Button] = {}
## Each Mod entry's Apply button and its cog, by its name, on the page that is open.
var _apply_buttons: Dictionary[String, Button] = {}
var _mod_icons: Dictionary[String, ModIcon] = {}
## The Collection Window while a Mod is being applied, or null.
var _applying: CollectionWindow = null
## Each Armor Slot as drawn, its picture, and the Armor Worn there, if any.
var _slot_nodes: Dictionary[Armor.Slot, Control] = {}
var _slot_pictures: Dictionary[Armor.Slot, TextureRect] = {}
var _slot_armor: Dictionary[Armor.Slot, Armor] = {}


## A closed Satchel of [param run]'s, laid over everything on [param host], which is a shop
## that buys from it when [param at_shop].
static func over(host: Control, run: Run, at_shop: bool = false) -> SatchelWindow:
	var made: SatchelWindow = SatchelWindow.new()
	made._run = run
	made._is_at_shop = at_shop
	host.add_child(made)
	return made


## How many frames a picture waits for before it is taken: [param usual], or longer when
## [param arguments] open the Collection Window for a Mod.
static func picture_frames(arguments: PackedStringArray, usual: int) -> int:
	for argument: String in arguments:
		if argument.begins_with(APPLY_FLAG) and argument != APPLY_FLAG:
			return APPLY_PICTURE_FRAMES
	return usual


func _init() -> void:
	name = "Satchel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Eases at [param speed]'s pace when [param is_paced], and at once when not.
func use_pace(is_paced: bool, speed: GameSpeed.Speed) -> void:
	ease_seconds = GameSpeed.seconds(Pacing.EASE_SECONDS, speed) if is_paced else 0.0
	glide_seconds = GameSpeed.seconds(SatchelLook.GLIDE_SECONDS, speed) if is_paced else 0.0
	light_seconds = GameSpeed.seconds(SatchelLook.LIGHT_SECONDS, speed) if is_paced else 0.0


## Opens the Satchel on the Armor page, easing in.
func open() -> void:
	if is_open():
		return
	_page = Page.ARMOR
	_build()
	Easing.fade_in(_screen, ease_seconds)


## Closes the Satchel, easing out. What is Worn is kept, as the run holds it. While a Mod is
## being applied it closes the Collection Window in its place, and the Satchel stays open.
func close() -> void:
	if not is_open():
		return
	if _applying != null:
		_applying.close()
		return
	var leaving: Control = _screen
	_forget()
	Easing.fade_out_and_free(leaving, ease_seconds)
	closed.emit()


func is_open() -> bool:
	return _screen != null


## Whether it is open at a shop, which buys from it.
func is_at_shop() -> bool:
	return _is_at_shop


## The sell button of the entry named [param entry_name] on the open page, or null for none.
func sell_button_of(entry_name: String) -> Button:
	return _sell_buttons.get(entry_name, null) as Button


## The Apply button of the Mod's entry named [param entry_name] on the open page, or null.
func apply_button_of(entry_name: String) -> Button:
	return _apply_buttons.get(entry_name, null) as Button


## The Collection Window while a Mod is being applied, or null.
func collection_window() -> CollectionWindow:
	return _applying


## Opens the Collection Window on the cards [param mod], which is held, could go on, as its
## entry's Apply does. Nothing opens while no card can take it.
func open_apply(mod: Mod) -> void:
	if not is_open() or _applying != null or not _run.can_apply_mods() or _run.held_mods.count_of(mod) == 0 \
			or not _run.held_mods.has_candidates(mod, _run.collection, _run.basic_lands):
		return
	_applying = CollectionWindow.for_mod(self, _run, ease_seconds, mod, working_deck)
	_applying.applied.connect(_on_applied.bind(mod))
	_applying.closed.connect(func() -> void: _applying = null)


## A Mod's cog turns while the cursor is over its entry and stops where it is when the cursor
## leaves (conventions, "Ask where the cursor is each frame").
func _process(_delta: float) -> void:
	if _mod_icons.is_empty() or _scroll == null:
		return
	var cursor: Vector2 = get_global_mouse_position()
	var is_over_list: bool = _applying == null and _scroll.get_global_rect().has_point(cursor)
	for entry_name: String in _mod_icons:
		_mod_icons[entry_name].set_turning(is_over_list and _entry_nodes.has(entry_name)
				and _entry_nodes[entry_name].get_global_rect().has_point(cursor))


func page() -> Page:
	return _page


## Opens [param shown]'s page, as its tab does.
func show_page(shown: Page) -> void:
	_page = shown
	_build_page()


## The window itself, or null while closed.
func window() -> Control:
	return _window


func tab(of_page: Page) -> Button:
	return _tabs.get(of_page, null) as Button


func close_button() -> Button:
	return _close


## What the open page lists, in order.
func entries() -> Array[SatchelEntry]:
	return _entries.duplicate()


## The titles of the open page's entries, in order: "Big Gulp ×2".
func titles() -> Array[String]:
	var found: Array[String] = []
	for entry: SatchelEntry in _entries:
		found.append(entry.title())
	return found


## The entry of the open page named [param entry_name], or null.
func entry_of(entry_name: String) -> SatchelEntry:
	for entry: SatchelEntry in _entries:
		if entry.name == entry_name:
			return entry
	return null


## The panel drawn for the entry named [param entry_name], or null.
func entry_node(entry_name: String) -> Control:
	return _entry_nodes.get(entry_name, null) as Control


## The picture on the entry named [param entry_name]: a TextureRect of its Armor Icon, its
## ModIcon or its PotionArt.
func picture_of(entry_name: String) -> Control:
	return _pictures.get(entry_name, null) as Control


## Whether the picture on the entry named [param entry_name] stands on a plate of its own.
func has_plate(entry_name: String) -> bool:
	return picture_of(entry_name) is PotionArt


## The star marking the entry named [param entry_name] as Worn, shown only while it is.
func star_of(entry_name: String) -> Control:
	return _stars.get(entry_name, null) as Control


## The words of the entry named [param entry_name], top to bottom: its title, its type line
## and what it does.
func texts_of(entry_name: String) -> Array[String]:
	var found: Array[String] = []
	found.assign(_texts.get(entry_name, []))
	return found


## What an empty page reads, or "" while it lists something.
func empty_words() -> String:
	return _empty.text if _empty != null else ""


## The open page's scrolling list, or null while it is empty.
func scroll() -> ScrollContainer:
	return _scroll


func hero_name() -> String:
	return _hero_name.text if _hero_name != null else ""


func hero_portrait() -> Texture2D:
	return _hero_portrait.texture if _hero_portrait != null else null


## [param slot] as drawn in the Worn column.
func slot_node(slot: Armor.Slot) -> Control:
	return _slot_nodes.get(slot, null) as Control


## What [param slot] shows: the Armor Icon of what is Worn there, or its faint outline.
func slot_picture(slot: Armor.Slot) -> TextureRect:
	return _slot_pictures.get(slot, null) as TextureRect


## The Armor [param slot] shows as Worn, or null.
func slot_armor(slot: Armor.Slot) -> Armor:
	return _slot_armor.get(slot, null) as Armor


func _forget() -> void:
	_screen = null
	_window = null
	_worn_column = null
	_page_panel = null
	_tab_nodes.clear()
	_tabs.clear()
	_close = null
	_scroll = null
	_empty = null
	_hero_name = null
	_hero_portrait = null
	_entries.clear()
	_entry_nodes.clear()
	_pictures.clear()
	_stars.clear()
	_texts.clear()
	_titles.clear()
	_sell_buttons.clear()
	_apply_buttons.clear()
	_mod_icons.clear()
	_slot_nodes.clear()
	_slot_pictures.clear()
	_slot_armor.clear()
	if _applying != null:
		_applying.queue_free()
		_applying = null


func _build() -> void:
	_screen = Control.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)
	# The dimmed ground: it keeps clicks from whatever is under it, and a click on it closes.
	var dim: ColorRect = ColorRect.new()
	dim.color = SatchelLook.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(event: InputEvent) -> void:
		var press: InputEventMouseButton = event as InputEventMouseButton
		if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			# Not while the press is being handled: closing frees the dimmed ground.
			close.call_deferred())
	_screen.add_child(dim)
	var at: Vector2 = SatchelLook.window_position()
	var shadow: Panel = Panel.new()
	shadow.position = at
	shadow.size = SatchelLook.WINDOW_SIZE
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.add_theme_stylebox_override("panel", SatchelLook.shadow_style())
	_screen.add_child(shadow)
	_window = Panel.new()
	_window.position = at
	_window.size = SatchelLook.WINDOW_SIZE
	_window.mouse_filter = Control.MOUSE_FILTER_STOP
	_window.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_window.add_theme_stylebox_override("panel", SatchelLook.window_style())
	_screen.add_child(_window)
	var stitches: Control = Control.new()
	stitches.size = SatchelLook.WINDOW_SIZE
	stitches.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stitches.draw.connect(func() -> void:
		for dot: Vector2 in SatchelLook.stitches():
			stitches.draw_rect(Rect2(dot, Vector2(2, 2)), SatchelLook.STITCH))
	_window.add_child(stitches)
	var flap: TextureRect = _picture(SatchelLook.flap_texture())
	flap.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	flap.position = Vector2(2, 2)
	_window.add_child(flap)
	var title: Label = _text(TITLE, 34, SatchelLook.CREAM, true)
	title.position = Vector2(0, 8)
	title.size = Vector2(SatchelLook.WINDOW_SIZE.x, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	title.add_theme_constant_override("shadow_offset_y", 2)
	_window.add_child(title)
	_close = _close_button()
	_window.add_child(_close)
	_build_worn_column()
	_build_page()


## The Worn column: the Hero's Portrait and name, then the three Armor Slots, head to foot.
func _build_worn_column() -> void:
	if _worn_column != null:
		_worn_column.queue_free()
	_slot_nodes.clear()
	_slot_pictures.clear()
	_slot_armor.clear()
	var column: Panel = Panel.new()
	column.position = SatchelLook.WORN_RECT.position
	column.size = SatchelLook.WORN_RECT.size
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_stylebox_override("panel", SatchelLook.set_in_style(SatchelLook.SET_IN, SatchelLook.SET_IN_RADIUS))
	var rows: VBoxContainer = VBoxContainer.new()
	rows.set_anchors_preset(Control.PRESET_FULL_RECT)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", SatchelLook.WORN_GAP)
	column.add_child(rows)
	var side: float = 32.0 * SatchelLook.PORTRAIT_SCALE
	var frame: Panel = Panel.new()
	frame.custom_minimum_size = Vector2(side + 8, side + 8)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", SatchelLook.set_in_style(SatchelLook.SLOT_GROUND, 6))
	_hero_portrait = _picture(_run.hero.portrait)
	_hero_portrait.position = Vector2(4, 4)
	_hero_portrait.size = Vector2(side, side)
	frame.add_child(_hero_portrait)
	rows.add_child(frame)
	_hero_name = _text(_run.hero_name(), 28, SatchelLook.CREAM, true)
	_hero_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_hero_name)
	for slot: Armor.Slot in Armor.Slot.values():
		var made: Control = _armor_slot(slot, _run.held_armor.worn_in(slot))
		made.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rows.add_child(made)
	_worn_column = column
	_window.add_child(column)


## An Armor Slot: the Armor Worn there, its icon on the slot's dark square, or the faint
## outline of its kind.
func _armor_slot(slot: Armor.Slot, worn: Armor) -> Control:
	var tile: Panel = Panel.new()
	tile.custom_minimum_size = Vector2(SatchelLook.TILE_SIDE, SatchelLook.TILE_SIDE)
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tile.add_theme_stylebox_override("panel", SatchelLook.set_in_style(SatchelLook.SLOT_GROUND, 0))
	var picture: TextureRect = _picture(worn.icon if worn != null else SatchelLook.slot_outline(slot))
	picture.position = Vector2(SatchelLook.ICON_SCALE, SatchelLook.ICON_SCALE)
	picture.size = Vector2(SatchelLook.ICON_SIDE, SatchelLook.ICON_SIDE)
	tile.add_child(picture)
	_slot_nodes[slot] = tile
	_slot_pictures[slot] = picture
	if worn == null:
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tile
	_slot_armor[slot] = worn
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.gui_input.connect(func(event: InputEvent) -> void:
		var press: InputEventMouseButton = event as InputEventMouseButton
		if press == null or not press.pressed:
			return
		if press.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			_run.held_armor.take_off(slot)
			_show_worn.call_deferred()
		elif press.button_index == MOUSE_BUTTON_RIGHT:
			accept_event()
			_show_entry(worn))
	return tile


## The open page, its tabs over it: its entries in a scrolling list, or its "No … held." line.
func _build_page() -> void:
	if _page_panel != null:
		_page_panel.queue_free()
	for node: Control in _tab_nodes:
		node.queue_free()
	_tab_nodes.clear()
	_tabs.clear()
	_scroll = null
	_empty = null
	_entry_nodes.clear()
	_pictures.clear()
	_stars.clear()
	_texts.clear()
	_titles.clear()
	_sell_buttons.clear()
	_apply_buttons.clear()
	_mod_icons.clear()
	_entries = SatchelEntries.of(_run, _page)
	var panel: Panel = Panel.new()
	panel.position = SatchelLook.PAGE_RECT.position
	panel.size = SatchelLook.PAGE_RECT.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The tabs cover its whole top, so its top corners are square.
	var ground: StyleBoxFlat = SatchelLook.set_in_style(SatchelLook.SET_IN, SatchelLook.SET_IN_RADIUS)
	ground.corner_radius_top_left = 0
	ground.corner_radius_top_right = 0
	panel.add_theme_stylebox_override("panel", ground)
	_page_panel = panel
	_window.add_child(panel)
	_add_tabs()
	if _entries.is_empty():
		_empty = _text(SatchelEntries.EMPTY_WORDS[_page], 26, SatchelLook.CREAM_MUTED, false)
		_empty.set_anchors_preset(Control.PRESET_FULL_RECT)
		_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		panel.add_child(_empty)
		return
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(SatchelLook.PAGE_PADDING, SatchelLook.PAGE_PADDING)
	_scroll.size = SatchelLook.PAGE_RECT.size - Vector2(SatchelLook.PAGE_PADDING, SatchelLook.PAGE_PADDING) * 2.0
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(SatchelLook.SCROLL_WIDTH, 0)
	bar.add_theme_stylebox_override("scroll", SatchelLook.flat(SatchelLook.SLOT_GROUND, SatchelLook.SCROLL_WIDTH / 2))
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, SatchelLook.flat(
			SatchelLook.STITCH.darkened(0.25 if state == "grabber" else 0.1), SatchelLook.SCROLL_WIDTH / 2))
	panel.add_child(_scroll)
	var room: MarginContainer = MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_theme_constant_override("margin_right", SatchelLook.SCROLL_ROOM)
	_scroll.add_child(room)
	var list: VBoxContainer = VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_theme_constant_override("separation", SatchelLook.ENTRY_GAP)
	room.add_child(list)
	for entry: SatchelEntry in _entries:
		var made: PanelContainer = _entry_panel(entry)
		list.add_child(made)
		_ignore_mouse_below(made)
		if entry.takes_clicks():
			_make_clickable(made, entry)


func _add_tabs() -> void:
	var spans: Array[Vector2i] = SatchelLook.tab_spans(SatchelEntries.PAGES.size(), SatchelLook.PAGE_RECT.size.x - 2.0)
	# The open tab is added last, so that its feet lie over its neighbors'.
	var order: Array[int] = []
	for index: int in SatchelEntries.PAGES.size():
		if SatchelEntries.PAGES[index] != _page:
			order.append(index)
	order.append(SatchelEntries.PAGES.find(_page))
	for index: int in order:
		var shown: Page = SatchelEntries.PAGES[index]
		var is_open_tab: bool = shown == _page
		var left: int = spans[index].x
		var width: int = spans[index].y
		var height: int = SatchelLook.TAB_HEIGHT if is_open_tab else SatchelLook.TAB_HEIGHT - SatchelLook.TAB_LOW
		var button: Button = Button.new()
		button.text = SatchelEntries.PAGE_NAMES[shown]
		button.position = SatchelLook.PAGE_RECT.position + Vector2(left, -height)
		button.size = Vector2(width, height)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_override("font", UiText.bold())
		button.add_theme_font_size_override("font_size", 24)
		for state: String in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state: String in ["font_color", "font_pressed_color"]:
			button.add_theme_color_override(state, SatchelLook.CREAM if is_open_tab else SatchelLook.CREAM_MUTED)
		for state: String in ["font_hover_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(state, SatchelLook.CREAM)
		# Its face is drawn behind its name, and goes with it. The open tab's last two rows lie
		# over the page's top edge; another tab's own edge does.
		var face: TextureRect = _picture(SatchelLook.tab_texture(width, height, is_open_tab, index > 0,
			index < SatchelEntries.PAGES.size() - 1))
		face.expand_mode = TextureRect.EXPAND_KEEP_SIZE
		face.show_behind_parent = true
		face.position = Vector2(-SatchelLook.TAB_FLARE, 0.0 if is_open_tab else 2.0)
		button.add_child(face)
		if not is_open_tab:
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.mouse_entered.connect(button.set_modulate.bind(SatchelLook.HOVER))
			button.mouse_exited.connect(button.set_modulate.bind(Color.WHITE))
		button.pressed.connect(show_page.bind(shown))
		_window.add_child(button)
		_tab_nodes.append(button)
		_tabs[shown] = button
	# The window's other parts stay over the tabs' faces.
	_window.move_child(_close, -1)


## An entry: its picture, its name and count with the Worn star on the Armor page, its type
## line, and what it does, on parchment as tall as its words need.
func _entry_panel(entry: SatchelEntry) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(SatchelLook.ENTRY_WIDTH, 0.0)
	panel.add_theme_stylebox_override("panel", SatchelLook.paper_style(0))
	panel.resized.connect(_fit_paper.bind(panel))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", SatchelLook.ENTRY_SEPARATION)
	panel.add_child(row)
	var picture: Control = SatchelLook.entry_picture(entry, true)
	if picture is ModIcon:
		_mod_icons[entry.name] = picture as ModIcon
	var tile: Control = Control.new()
	tile.custom_minimum_size = Vector2(SatchelLook.TILE_SIDE, SatchelLook.TILE_SIDE)
	tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tile.add_child(picture)
	row.add_child(tile)
	_pictures[entry.name] = picture
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 2)
	row.add_child(column)
	var heading: HBoxContainer = HBoxContainer.new()
	column.add_child(heading)
	var title: Label = _text(entry.title(), 26, SatchelLook.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	_titles[entry.name] = title
	var sells: bool = _is_at_shop and _run.can_sell_item(_item_of(entry))
	var texts: Array[String] = [entry.title(), entry.type_line]
	if entry.armor != null:
		var star: TextureRect = _picture(load(SatchelLook.STAR) as Texture2D)
		star.custom_minimum_size = Vector2(11, 11) * SatchelLook.STAR_SCALE
		star.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		star.visible = entry.is_worn
		heading.add_child(star)
		_stars[entry.name] = star
	column.add_child(_text(entry.type_line, 20, SatchelLook.INK_MUTED, false))
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	column.add_child(gap)
	for line: String in entry.lines:
		var words: SymbolLabel = SymbolLabel.new()
		# Its final width from the start, so that it is never laid out wrapping narrower.
		words.custom_minimum_size = Vector2(SatchelLook.words_width(sells, entry.mod != null), 0.0)
		words.set_font_size(20)
		words.write_in(line, SatchelLook.INK)
		column.add_child(words)
		texts.append(line)
	if entry.mod != null:
		row.add_child(_apply_button(entry))
	if sells:
		row.add_child(_sell_button(entry))
	_entry_nodes[entry.name] = panel
	_texts[entry.name] = texts
	return panel


## Paints [param panel]'s parchment for the height it is now, once it is as wide as an entry,
## and only when that height has changed.
func _fit_paper(panel: PanelContainer) -> void:
	var height: int = int(panel.size.y)
	if panel.size.x < SatchelLook.ENTRY_WIDTH or panel.get_meta(&"paper_height", -1) == height:
		return
	panel.set_meta(&"paper_height", height)
	panel.add_theme_stylebox_override("panel", SatchelLook.paper_style(height))


## Lets a click on [param panel] put [param entry]'s Armor on, or take it off if it is Worn.
## The parchment lightens under the cursor, which becomes a pointing hand.
func _make_clickable(panel: PanelContainer, entry: SatchelEntry) -> void:
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.mouse_entered.connect(panel.set_self_modulate.bind(SatchelLook.HOVER))
	panel.mouse_exited.connect(panel.set_self_modulate.bind(Color.WHITE))
	panel.gui_input.connect(func(event: InputEvent) -> void:
		var press: InputEventMouseButton = event as InputEventMouseButton
		if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
			return
		accept_event()
		if _run.held_armor.is_worn(entry.armor):
			_run.held_armor.take_off(entry.armor.slot)
		else:
			_run.held_armor.put_on(entry.armor)
		_show_worn.call_deferred())


## Shows what is Worn now without building the page again, so it stays scrolled where it was:
## each entry's star, and the Worn column.
func _show_worn() -> void:
	if not is_open():
		return
	for entry: SatchelEntry in _entries:
		if entry.armor == null:
			continue
		entry.is_worn = _run.held_armor.is_worn(entry.armor)
		if _stars.has(entry.name):
			_stars[entry.name].visible = entry.is_worn
	_build_worn_column()


## Opens the Armor page if another is open, glides the list to [param armor]'s entry, at the
## top where the list is long enough, and lights that entry for a moment.
func _show_entry(armor: Armor) -> void:
	if _page != Page.ARMOR:
		show_page(Page.ARMOR)
	# The list is laid out a frame after it is built.
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_open() or _scroll == null or not _entry_nodes.has(armor.name):
		return
	var entry: Control = _entry_nodes[armor.name]
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	var to: int = int(clampf(entry.position.y, 0.0, maxf(0.0, bar.max_value - bar.page)))
	if glide_seconds <= 0.0:
		_scroll.scroll_vertical = to
	else:
		_scroll.create_tween().tween_property(_scroll, "scroll_vertical", to, glide_seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if light_seconds > 0.0:
		entry.modulate = SatchelLook.LIGHT
		entry.create_tween().tween_property(entry, "modulate", Color.WHITE, light_seconds)


func _close_button() -> Button:
	var button: Button = Button.new()
	button.text = CLOSE
	button.position = SatchelLook.CLOSE_RECT.position
	button.size = SatchelLook.CLOSE_RECT.size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", UiText.bold())
	button.add_theme_font_size_override("font_size", 26)
	SteelFrame.frame_roomy(button, SatchelLook.CLOSE_FILL, int(SatchelLook.CLOSE_RECT.size.y))
	button.pressed.connect(close, CONNECT_DEFERRED)
	return button


## Makes everything inside [param node], but not [param node] itself, deaf to the mouse, so a
## click anywhere on an entry is the entry's, but on its sell button or its Apply button, which
## take their own. A wheel still scrolls the list.
func _ignore_mouse_below(node: Node) -> void:
	for child: Node in node.get_children():
		var control: Control = child as Control
		if control != null and not control.has_meta(_TAKES_CLICKS):
			control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse_below(child)


## The Item [param entry] lists: its Armor, its Mod or its Potion.
static func _item_of(entry: SatchelEntry) -> Resource:
	if entry.armor != null:
		return entry.armor
	if entry.mod != null:
		return entry.mod
	return entry.potion


## [param entry]'s sell button: "Sell" with the coin and what the shop pays. The first click
## turns it into "Confirm", the second sells one, and the cursor leaving it turns it back. It
## keeps one width throughout, so that the second click lands on it too.
func _sell_button(entry: SatchelEntry) -> Button:
	var item: Resource = _item_of(entry)
	var button: Button = StoreLook.price_button(SELL)
	button.set_meta(_TAKES_CLICKS, true)
	button.set_meta(StoreLook.HELD_WIDTH, SatchelLook.SELL_WIDTH)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var word: Label = button.get_node("Row/Word") as Label
	StoreLook.set_button_price(button, Prices.sale_of_item(item), true, true)
	var disarm: Callable = func() -> void:
		# Not while the entry it is on is going: the cursor leaves it as it is taken away.
		if not button.is_inside_tree() or button.is_queued_for_deletion() or word.text == SELL:
			return
		word.text = SELL
		StoreLook.set_button_price(button, Prices.sale_of_item(item), true, true)
	button.mouse_exited.connect(disarm)
	button.pressed.connect(func() -> void:
		if word.text == SELL:
			word.text = CONFIRM
			StoreLook.set_button_price(button, -1, true, true)
			return
		disarm.call()
		_sell_one(entry))
	_sell_buttons[entry.name] = button
	return button


## [param entry]'s Apply button, a Mod's: it opens the Collection Window on the cards the Mod
## could go on, and is gray, saying why as its tooltip, while no card can take it.
func _apply_button(entry: SatchelEntry) -> Button:
	var button: Button = StoreLook.button(APPLY)
	button.set_meta(_TAKES_CLICKS, true)
	button.custom_minimum_size.x = SatchelLook.APPLY_WIDTH
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(open_apply.bind(entry.mod))
	_apply_buttons[entry.name] = button
	_show_apply(entry)
	return button


## Lets [param entry]'s Apply button be pressed while some card can take its Mod. At a Chaos
## Node whose Dilemma is unanswered it is off without a word, as the Run Bar's Deckbox button is
## (ADR 0110).
func _show_apply(entry: SatchelEntry) -> void:
	var button: Button = _apply_buttons[entry.name]
	var has_candidates: bool = _run.held_mods.has_candidates(entry.mod, _run.collection, _run.basic_lands)
	var can_apply: bool = has_candidates and _run.can_apply_mods()
	button.disabled = not can_apply
	button.tooltip_text = "" if has_candidates else NO_CANDIDATES
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_apply else Control.CURSOR_ARROW


## [param mod] went on [param card] in the Collection Window, which is closing: one of it is
## used up, and every other Mod's Apply is shown for the cards as they are now.
func _on_applied(card: DeckbuilderCard, mod: Mod) -> void:
	for entry: SatchelEntry in _entries.duplicate():
		if entry.mod == mod:
			_use_up_one(entry)
	for entry: SatchelEntry in _entries:
		if entry.mod != null and _apply_buttons.has(entry.name):
			_show_apply(entry)
	mod_applied.emit(card)


## Sells one of [param entry]'s Item to the shop: its count drops, or its entry goes with the
## last of it, and the Worn column shows a Worn Armor sold off it.
func _sell_one(entry: SatchelEntry) -> void:
	var item: Resource = _item_of(entry)
	if _run.sell_item(item) != "":
		return
	_use_up_one(entry)
	if entry.armor != null:
		_show_worn()
	sold.emit()


## Shows one fewer of [param entry]'s Item, which the run no longer holds: its count drops, or
## its entry goes with the last of it, the page staying scrolled where it was.
func _use_up_one(entry: SatchelEntry) -> void:
	entry.count -= 1
	if entry.count > 0:
		_titles[entry.name].text = entry.title()
		_texts[entry.name][0] = entry.title()
		return
	var panel: Control = _entry_nodes[entry.name]
	for buttons: Dictionary in [_sell_buttons, _apply_buttons]:
		if buttons.has(entry.name):
			(buttons[entry.name] as Button).disabled = true
	for found: Dictionary in [_entry_nodes, _pictures, _stars, _texts, _titles, _sell_buttons, _apply_buttons, _mod_icons]:
		found.erase(entry.name)
	_entries.erase(entry)
	Easing.fade_out_and_free(panel, ease_seconds)
	if _entries.is_empty():
		# The page says what it holds none of; not while the press is being handled, since
		# that frees the button pressed.
		_build_page.call_deferred()


func _picture(texture: Texture2D) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.texture = texture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


func _text(text: String, font_size: int, color: Color, is_bold: bool) -> Label:
	var made: Label = Label.new()
	made.text = text
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_font_size_override("font_size", font_size)
	made.add_theme_color_override("font_color", color)
	if is_bold:
		made.add_theme_font_override("font", UiText.bold())
	return made
