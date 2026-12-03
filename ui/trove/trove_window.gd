class_name TroveWindow
extends Control
## The Trove's window (game glossary; milestone 26, signed off as prototypes/trove_screen/,
## layout B): the three Items a Trove offers, over the Stage Map, which it dims below the Run
## Bar. It opens when the glide onto a Trove's Node ends, fading in with the dimming over
## TroveLook.FADE_SECONDS at Blazing, at the Game Speed, slow at both ends and without rising
## into place. On a Stage Map that begins with the Hero on a Trove whose Items are still
## offered (back from the Deckbox, or on Continue) it is there at once, under the Scene Fade.
##
## In the Spoils' window style, edged in the Steel Rim (WindowLook), with "Trove" on the
## Spoils' gray bar across its top. Down its left stands the Worn column as the Satchel has it:
## the Hero's Portrait, their name and the three Armor Slots, each showing the Armor Worn there
## or the faint outline of its kind. Beside it the three Items are stacked on parchment as the
## Satchel's entries are (SatchelEntries), sharing the column's height, each with its own Take
## button. A first click on Take turns it to Confirm, the cursor leaving turns it back, and a
## second click takes the Item through RunFlow, which saves the run: its entry is ringed in
## white while the other two fade to a quarter over the fade, an Armor put on shows in its
## Armor Slot at once, ringed too, and no button takes a click. After TroveLook.HOLD_SECONDS at
## the Game Speed the window fades out as it faded in, and the Stage Map takes clicks again from
## the moment it starts to. Nothing but a take closes it: not a click on the dimmed ground, nor
## a key. The Run Bar's Satchel and Deckbox buttons work above the dimming, the Satchel opening
## over the window.
##
## Barred Armor Slots wait for Statuses (milestone 33).

## The window has begun to fade out after a take; the Stage Map takes clicks again.
signal closed

## Opens the Stage Map of a debug run walked onto a Trove (S12): --run-seed=N, --stage=red and
## --tier=N as --stage-map takes them, and --screenshot=.
const FLAG: String = "--trove"
const TITLE: String = "Trove"
const TAKE: String = "Take"
const CONFIRM: String = "Confirm"

## How long it fades in and out, and how long a take shows before it does: none until
## use_pace() gives the Game Speed's, so that a test sees everything at once.
var fade_seconds: float = 0.0
var hold_seconds: float = 0.0

var _run: Run = null
var _items: Array[Resource] = []
var _entries: Array[SatchelEntry] = []
## The dimming and the window, faded in and out together; null while closed.
var _layer: Control = null
var _window: PanelContainer = null
var _body: HBoxContainer = null
## The layer fading out after a take, until it is gone.
var _leaving: Control = null
var _fade: Tween = null
var _worn_column: Control = null
var _hero_name: Label = null
var _hero_portrait: TextureRect = null
var _slot_pictures: Dictionary[Armor.Slot, TextureRect] = {}
var _slot_armor: Dictionary[Armor.Slot, Armor] = {}
## Each entry as drawn, by its place: the shadowed frame that fades, the parchment that is
## ringed, its picture, its words top to bottom, and its Take button.
var _frames: Array[Control] = []
var _panels: Array[PanelContainer] = []
var _pictures: Array[Control] = []
var _texts: Array[Array] = []
var _takes: Array[Button] = []
## The place of the Item taken, or -1; and the Armor Slot a taken Armor was put on in, or -1.
var _taken: int = -1
var _put_on_slot: int = -1
## The time left before the window closes after a take, or below zero while none is taken.
var _hold_left: float = -1.0


## A closed Trove's window over [param host], showing what [param run]'s Trove offers once
## opened.
static func over(host: Control, run: Run) -> TroveWindow:
	var made: TroveWindow = TroveWindow.new()
	made._run = run
	host.add_child(made)
	return made


## Walks [param run]'s Hero onto the first Trove a Path leads to, each encounter on the way,
## its Elite Encounter among them, counted as won and a Dilemma answered in passing, for the
## --trove flag (S12). A map with no Trove ahead is left as it is.
static func walk_to_a_trove(run: Run) -> void:
	var visit: StageVisit = run.stage_visit
	if not visit.map.leads_to(visit.current, StageMap.Kind.TROVE):
		return
	for step: int in StageMap.ROWS * StageMap.COLUMNS:
		if visit.node().kind == StageMap.Kind.TROVE:
			return
		if visit.must_play():
			run.record_encounter(true)
			continue
		if visit.must_answer():
			run.answer_in_passing()
			continue
		var choices: Array[int] = visit.choices()
		if choices.is_empty():
			return
		var next: int = choices[0]
		for id: int in choices:
			if visit.map.leads_to(id, StageMap.Kind.TROVE):
				next = id
				break
		run.move_to(next)


func _init() -> void:
	name = "Trove"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Fades and holds at [param speed]'s pace when [param is_paced], and at once when not.
func use_pace(is_paced: bool, speed: GameSpeed.Speed) -> void:
	fade_seconds = GameSpeed.seconds(TroveLook.FADE_SECONDS, speed) if is_paced else 0.0
	hold_seconds = GameSpeed.seconds(TroveLook.HOLD_SECONDS, speed) if is_paced else 0.0


## Opens on what the Trove the Hero stands on offers, fading in.
func open() -> void:
	if not _build():
		return
	if fade_seconds > 0.0:
		_layer.modulate.a = 0.0
		_fade_to(_layer, 1.0)


## Opens on what the Trove the Hero stands on offers, there at once.
func open_at_once() -> void:
	_build()


## Whether it is open: from the moment it opens until it begins to fade out after a take.
func is_open() -> bool:
	return _layer != null


## The dimming and the window, which fade together, or null while closed.
func layer() -> Control:
	return _layer


## What is fading out after a take, until it is gone, or null.
func leaving() -> Control:
	return _leaving if is_instance_valid(_leaving) else null


## The window itself, or null while closed.
func window() -> Control:
	return _window


## The Items offered when it opened, in order.
func items() -> Array[Resource]:
	return _items.duplicate()


## Each Item as the Satchel lists it, in order.
func entries() -> Array[SatchelEntry]:
	return _entries.duplicate()


## The entry of the Item [param index] as drawn, which fades when another is taken.
func entry_node(index: int) -> Control:
	return _frames[index] if index >= 0 and index < _frames.size() else null


## The picture on the entry of the Item [param index]: a TextureRect of its Armor Icon, its
## ModIcon or its PotionArt.
func picture_of(index: int) -> Control:
	return _pictures[index] if index >= 0 and index < _pictures.size() else null


## Whether the picture on the entry of the Item [param index] stands on a plate of its own.
func has_plate(index: int) -> bool:
	return picture_of(index) is PotionArt


## The words of the entry of the Item [param index], top to bottom: its name, its type line and
## what it does.
func texts_of(index: int) -> Array[String]:
	var found: Array[String] = []
	if index >= 0 and index < _texts.size():
		found.assign(_texts[index])
	return found


func take_button(index: int) -> Button:
	return _takes[index] if index >= 0 and index < _takes.size() else null


## The place of the Item taken, or -1 while none is.
func taken() -> int:
	return _taken


## Whether the entry of the Item [param index] is ringed, as the one taken is.
func is_ringed(index: int) -> bool:
	return is_open() and index == _taken


func hero_name() -> String:
	return _hero_name.text if _hero_name != null else ""


func hero_portrait() -> Texture2D:
	return _hero_portrait.texture if _hero_portrait != null else null


## What [param slot] shows: the Armor Icon of what is Worn there, or its faint outline.
func slot_picture(slot: Armor.Slot) -> TextureRect:
	return _slot_pictures.get(slot, null) as TextureRect


## The Armor [param slot] shows as Worn, or null.
func slot_armor(slot: Armor.Slot) -> Armor:
	return _slot_armor.get(slot, null) as Armor


## Whether [param slot] is ringed, as the one a taken Armor was put on in is.
func is_slot_ringed(slot: Armor.Slot) -> bool:
	return is_open() and _put_on_slot == slot


## Shows what is Worn now in the Worn column, as after the Satchel put Armor on or took it off.
func show_worn() -> void:
	if is_open():
		_build_worn_column()


## Moves time on by [param delta] seconds: after a take, toward the window's closing.
func advance(delta: float) -> void:
	if _hold_left < 0.0:
		return
	_hold_left -= delta
	if _hold_left <= 0.0:
		_close()


func _process(delta: float) -> void:
	advance(delta)


## Builds the dimming and the window on what the Trove offers. False, building nothing, when it
## is open already or the Hero stands on no Trove that offers anything.
func _build() -> bool:
	if is_open() or _run.trove_offer() == null:
		return false
	_items = _run.trove_offer().items()
	_entries.clear()
	for item: Resource in _items:
		_entries.append(SatchelEntries.entry_of(item))
	_taken = -1
	_put_on_slot = -1
	_hold_left = -1.0
	_layer = Control.new()
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layer)
	# The dimming stops under the Run Bar, whose buttons stay lit. It takes the clicks that miss
	# the window, and does nothing with them.
	var dim: ColorRect = ColorRect.new()
	dim.color = TroveLook.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.offset_top = RunBar.HEIGHT
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(dim)
	var centered: CenterContainer = CenterContainer.new()
	centered.set_anchors_preset(Control.PRESET_FULL_RECT)
	centered.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(centered)
	_window = PanelContainer.new()
	_window.custom_minimum_size = Vector2(TroveLook.WINDOW_WIDTH, 0)
	_window.mouse_filter = Control.MOUSE_FILTER_STOP
	WindowLook.shade(_window)
	centered.add_child(_window)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", TroveLook.ROW_GAP)
	_window.add_child(column)
	column.add_child(_shadowed(_heading_bar(), SpoilsScreen.BAR_RADIUS + 2))
	_body = HBoxContainer.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override("separation", TroveLook.ROW_GAP)
	column.add_child(_body)
	_build_worn_column()
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_theme_constant_override("separation", TroveLook.ENTRY_GAP)
	_body.add_child(list)
	_frames.clear()
	_panels.clear()
	_pictures.clear()
	_texts.clear()
	_takes.clear()
	for index: int in _entries.size():
		list.add_child(_entry(index))
	return true


## "Trove", bold, on the Spoils' dithered gray bar.
func _heading_bar() -> Control:
	var bar: PanelContainer = PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, SpoilsScreen.BAR_HEIGHT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", DitherShading.plate(SpoilsScreen.BAR_COLOR.lightened(0.1),
			SpoilsScreen.BAR_COLOR.darkened(0.25), SpoilsScreen.BAR_EDGE, SpoilsScreen.BAR_RADIUS, 2, 0,
			SpoilsScreen.BAR_HEIGHT))
	var words: Label = _text(TITLE, 32, TroveLook.TEXT, true)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(words)
	return bar


## The Worn column, as the Satchel has it: the Hero's Portrait and name, then the three Armor
## Slots, head to foot. Built again in place whenever what is Worn changes.
func _build_worn_column() -> void:
	var at: int = 0
	if _worn_column != null:
		at = _worn_column.get_index()
		_body.remove_child(_worn_column)
		_worn_column.queue_free()
	_slot_pictures.clear()
	_slot_armor.clear()
	var column: PanelContainer = PanelContainer.new()
	column.custom_minimum_size = Vector2(TroveLook.COLUMN_WIDTH, 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_stylebox_override("panel", TroveLook.column_style())
	var rows: VBoxContainer = VBoxContainer.new()
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", TroveLook.COLUMN_GAP)
	column.add_child(rows)
	var frame: Panel = Panel.new()
	frame.custom_minimum_size = Vector2.ONE * (TroveLook.PORTRAIT_SIDE + 8)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", TroveLook.set_in(TroveLook.SLOT_GROUND, 6))
	_hero_portrait = _picture(_run.hero.portrait)
	_hero_portrait.position = Vector2(4, 4)
	_hero_portrait.size = Vector2.ONE * TroveLook.PORTRAIT_SIDE
	frame.add_child(_hero_portrait)
	rows.add_child(frame)
	_hero_name = _text(_run.hero_name(), 28, TroveLook.TEXT, true)
	_hero_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_hero_name)
	for slot: Armor.Slot in Armor.Slot.values():
		rows.add_child(_armor_slot(slot, _run.held_armor.worn_in(slot)))
	_worn_column = column
	_body.add_child(column)
	_body.move_child(column, at)


## An Armor Slot: the Armor Worn there on the slot's dark square, or the faint outline of its
## kind; ringed if a taken Armor was just put on in it.
func _armor_slot(slot: Armor.Slot, worn: Armor) -> Control:
	var square: Panel = Panel.new()
	square.custom_minimum_size = Vector2.ONE * (TroveLook.SLOT_SIDE + 4)
	square.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	square.mouse_filter = Control.MOUSE_FILTER_IGNORE
	square.add_theme_stylebox_override("panel", TroveLook.set_in(TroveLook.SLOT_GROUND, 0))
	var picture: TextureRect = _picture(worn.icon if worn != null else SatchelLook.slot_outline(slot))
	picture.position = Vector2(2, 2)
	picture.size = Vector2.ONE * TroveLook.SLOT_SIDE
	square.add_child(picture)
	_slot_pictures[slot] = picture
	if worn != null:
		_slot_armor[slot] = worn
	if _put_on_slot == slot:
		var ring: Panel = Panel.new()
		ring.size = square.custom_minimum_size
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.add_theme_stylebox_override("panel", TroveLook.ring(0))
		square.add_child(ring)
	return square


## The entry of the Item [param index]: its picture, its name, its type line and what it does,
## on parchment, with its Take button at its right.
func _entry(index: int) -> Control:
	var entry: SatchelEntry = _entries[index]
	var panel: PanelContainer = PanelContainer.new()
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", SatchelLook.paper_style(0))
	panel.resized.connect(_fit_paper.bind(panel))
	var ring: StyleBoxFlat = TroveLook.ring(SatchelLook.PAPER_RADIUS)
	panel.draw.connect(func() -> void:
		if is_ringed(index):
			panel.draw_style_box(ring, Rect2(Vector2.ZERO, panel.size)))
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", TroveLook.ENTRY_SEPARATION)
	panel.add_child(row)
	var picture: Control = SatchelLook.entry_picture(entry)
	var tile: Control = Control.new()
	tile.custom_minimum_size = Vector2.ONE * SatchelLook.TILE_SIDE
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(picture)
	row.add_child(tile)
	var block: VBoxContainer = VBoxContainer.new()
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block.alignment = BoxContainer.ALIGNMENT_CENTER
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_theme_constant_override("separation", 2)
	row.add_child(block)
	block.add_child(_text(entry.title(), 26, SatchelLook.INK, true))
	block.add_child(_text(entry.type_line, 20, SatchelLook.INK_MUTED, false))
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(gap)
	var texts: Array[String] = [entry.title(), entry.type_line]
	for line: String in entry.lines:
		var words: SymbolLabel = SymbolLabel.new()
		# Its final width from the start, so that it is never laid out wrapping narrower.
		words.custom_minimum_size = Vector2(TroveLook.words_width(), 0.0)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.set_font_size(20)
		words.write_in(line, SatchelLook.INK)
		block.add_child(words)
		texts.append(line)
	var take: Button = _take_button(index)
	row.add_child(take)
	var frame: PanelContainer = _shadowed(panel, SatchelLook.PAPER_RADIUS)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frames.append(frame)
	_panels.append(panel)
	_pictures.append(picture)
	_texts.append(texts)
	_takes.append(take)
	return frame


## Paints [param panel]'s parchment for the height it is now, only when that has changed.
func _fit_paper(panel: PanelContainer) -> void:
	var height: int = int(panel.size.y)
	if panel.get_meta(&"paper_height", -1) == height:
		return
	panel.set_meta(&"paper_height", height)
	panel.add_theme_stylebox_override("panel", SatchelLook.paper_style(height))


## The Take button of the Item [param index], in the Steel Frame as the Spoils' Continue is. Its
## first click turns it to Confirm, its second takes the Item, and the cursor leaving it turns
## it back, as the Satchel's sell button does.
func _take_button(index: int) -> Button:
	var button: Button = Button.new()
	button.text = TAKE
	button.custom_minimum_size = TroveLook.TAKE_SIZE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UiText.bold())
	button.add_theme_font_size_override("font_size", TroveLook.TAKE_FONT)
	SteelFrame.frame_roomy(button, SpoilsScreen.BUTTON_FILL, int(TroveLook.TAKE_SIZE.y))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
			"font_focus_color"]:
		button.add_theme_color_override(state, Color.WHITE)
	button.add_theme_color_override("font_disabled_color", ButtonShading.DISABLED_TEXT)
	button.pressed.connect(func() -> void:
		if _taken != -1:
			return
		if button.text == TAKE:
			button.text = CONFIRM
			return
		_take(index))
	button.mouse_exited.connect(func() -> void:
		# Not once an Item is taken, nor while the button is being taken away.
		if _taken == -1 and button.is_inside_tree() and not button.is_queued_for_deletion():
			button.text = TAKE)
	return button


## Takes the Item [param index]: the run holds it and is saved, its entry is ringed, the other
## two fade, an Armor put on shows in its Armor Slot, and no button takes a click; then, after
## the moment, the window closes.
func _take(index: int) -> void:
	var item: Resource = _items[index]
	var puts_on: bool = item is Armor and _run.held_armor.worn_in((item as Armor).slot) == null
	var refusal: String = RunFlow.take_from_trove(index)
	if refusal != "":
		push_error(refusal)
		return
	_taken = index
	for button: Button in _takes:
		button.disabled = true
		button.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_panels[index].queue_redraw()
	for other: int in _frames.size():
		if other != index:
			_fade_to(_frames[other], TroveLook.FADED)
	if puts_on:
		_put_on_slot = (item as Armor).slot
		_build_worn_column()
	_hold_left = hold_seconds


## Closes the window after a take: deaf to the mouse at once, it fades out as it faded in, and
## the Stage Map takes clicks again from now.
func _close() -> void:
	_hold_left = -1.0
	var leaving: Control = _layer
	_forget()
	leaving.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	if fade_seconds <= 0.0:
		remove_child(leaving)
		leaving.queue_free()
	else:
		_leaving = leaving
		_fade_to(leaving, 0.0).tween_callback(leaving.queue_free)
	closed.emit()


func _forget() -> void:
	_layer = null
	_window = null
	_body = null
	_worn_column = null
	_hero_name = null
	_hero_portrait = null
	_slot_pictures.clear()
	_slot_armor.clear()
	_frames.clear()
	_panels.clear()
	_pictures.clear()
	_texts.clear()
	_takes.clear()


## Fades [param item] to [param alpha] over the fade, slow at both ends, and says the fade, to
## follow it with more; or, where nothing is paced, sets it at once and says null.
func _fade_to(item: CanvasItem, alpha: float) -> Tween:
	if fade_seconds <= 0.0:
		item.modulate.a = alpha
		return null
	var fade: Tween = item.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(item, "modulate:a", alpha, fade_seconds)
	return fade


## [param item] in a frame that draws only a drop shadow, as the Spoils' parts cast.
func _shadowed(item: Control, radius: int) -> PanelContainer:
	var frame: PanelContainer = PanelContainer.new()
	frame.size_flags_horizontal = item.size_flags_horizontal
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", TroveLook.shadow_style(radius, SpoilsScreen.PART_SHADOW_DROP))
	frame.add_child(item)
	return frame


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
