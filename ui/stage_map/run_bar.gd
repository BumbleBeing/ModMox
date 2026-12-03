class_name RunBar
extends PanelContainer
## The Run Bar (game glossary) across the top of the Stage Map (milestone 17, signed off as
## prototypes/stage_map_screen): the Stage's name and Tier at the left, then the Hearts left
## and the gold held, a marker for each Starting Condition held for the next encounter (milestone
## 27), its sentence in a small panel under it while the cursor is on it, then the Satchel
## button, which opens the Satchel (milestone 24), and the Deckbox button. A plate with Dither Shading in the Spoils screen's window color, its buttons
## drawn as the Spoils screen's Continue is (milestone 18). The Hearts, the gold and the markers
## each stand on parchment of their own, the gold on the Store's gold panel, the markers' only
## while one is held.

signal satchel_pressed
signal deckbox_pressed

const HEIGHT: int = 96
## The Spoils screen's window color.
const SLATE: Color = Color("#4b3f3f")
const SLATE_BORDER: Color = Color("#14171c")
const TEXT: Color = Color8(228, 231, 238)
const MUTED: Color = Color8(154, 163, 181)
const ICONS: String = "res://ui/sprites/run_bar/%s.png"
## The 16 × 16 icons are drawn at twice their size.
const ICON_SCALE: int = 2
## The Spoils screen's Continue: its title bar gray (#656a75) darkened a fifth.
const BUTTON_FILL: Color = Color("#51555e")
const BUTTON_HEIGHT: int = 48
## A button is as wide as its name and icon, with this much room at each side.
const BUTTON_SIDE: int = 18
const SATCHEL: String = "Satchel"
const DECKBOX: String = "Deckbox"
## The widest a marker's panel grows before its sentence wraps.
const MARKER_PANEL_MOST: float = 520.0
## The room between the parchments, as between the buttons.
const PARCHMENT_GAP: int = 12
## The room inside a parchment at its sides.
const PARCHMENT_SIDE: int = 18

var _stage_name: Label
var _tier: Label
var _hearts: HBoxContainer
var _gold: Label
var _buttons: Dictionary[String, Button] = {}
var _markers: HBoxContainer
## The markers' parchment, shown only while a marker is on it.
var _markers_parchment: Control
var _marker_sentences: Array[String] = []
var _marker_panel: PanelContainer = null


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0, HEIGHT)
	var face: StyleBoxTexture = DitherShading.plate(SLATE.lightened(0.06), SLATE.darkened(0.3), SLATE_BORDER,
			0, 2, 0, HEIGHT)
	face.content_margin_left = 32
	face.content_margin_right = 32
	add_theme_stylebox_override("panel", face)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	add_child(row)

	var naming: VBoxContainer = VBoxContainer.new()
	naming.alignment = BoxContainer.ALIGNMENT_CENTER
	naming.add_theme_constant_override("separation", -4)
	row.add_child(naming)
	_stage_name = _text(30, TEXT, true)
	naming.add_child(_stage_name)
	_tier = _text(20, MUTED, false)
	naming.add_child(_tier)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var readouts: HBoxContainer = HBoxContainer.new()
	readouts.add_theme_constant_override("separation", PARCHMENT_GAP)
	readouts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(readouts)

	_hearts = HBoxContainer.new()
	_hearts.add_theme_constant_override("separation", 8)
	_hearts.alignment = BoxContainer.ALIGNMENT_CENTER
	readouts.add_child(_on_parchment(_hearts))

	var gold: Control = StoreLook.gold_panel(0)
	_gold = StoreLook.count_of(gold)
	readouts.add_child(gold)

	_markers = HBoxContainer.new()
	_markers.add_theme_constant_override("separation", 8)
	_markers.alignment = BoxContainer.ALIGNMENT_CENTER
	_markers_parchment = _on_parchment(_markers)
	_markers_parchment.visible = false
	readouts.add_child(_markers_parchment)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_add_button(buttons, SATCHEL, "satchel", satchel_pressed.emit)
	_add_button(buttons, DECKBOX, "deckbox", deckbox_pressed.emit)
	row.add_child(buttons)


## Shows [param run]: its Stage and Tier, its Hearts, full and empty, and its gold.
func show_run(run: Run) -> void:
	_stage_name.text = run.stage_visit.stage.name
	_tier.text = "Tier %d" % run.stage_visit.tier
	for child: Node in _hearts.get_children():
		_hearts.remove_child(child)
		child.queue_free()
	for index: int in Run.STARTING_HEARTS:
		_hearts.add_child(_icon("heart_full" if index < run.hearts else "heart_empty"))
	_gold.text = str(run.gold)
	_show_markers(run)


## Counts the gold shown from [param before] up or down to [param gold] over [param seconds],
## as the Store counts its gold.
func count_gold_from(before: int, gold: int, seconds: float) -> void:
	_gold.text = str(before)
	StoreLook.count_gold(_gold, gold, seconds)


## The sentence of each Starting Condition held for the next encounter, in the order of their
## markers.
func marker_sentences() -> Array[String]:
	return _marker_sentences.duplicate()


## The markers, one for each Starting Condition held for the next encounter.
func markers() -> Array[Control]:
	var found: Array[Control] = []
	for child: Node in _markers.get_children():
		if not child.is_queued_for_deletion():
			found.append(child as Control)
	return found


## The panel shown under a marker while the cursor is on it, or null.
func marker_panel() -> PanelContainer:
	return _marker_panel


## Shows the panel under [param marker] with [param sentence] in it, wrapped when long and kept
## on the screen.
func show_marker_panel(marker: Control, sentence: String) -> void:
	hide_marker_panel()
	_marker_panel = PanelContainer.new()
	_marker_panel.top_level = true
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = SLATE
	plate.border_color = SLATE_BORDER
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(6)
	plate.content_margin_left = 14
	plate.content_margin_right = 14
	plate.content_margin_top = 8
	plate.content_margin_bottom = 8
	_marker_panel.add_theme_stylebox_override("panel", plate)
	_marker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words: Label = _text(20, TEXT, false)
	words.text = sentence
	if words.get_minimum_size().x > MARKER_PANEL_MOST:
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size = Vector2(MARKER_PANEL_MOST, 0)
	_marker_panel.add_child(words)
	add_child(_marker_panel)
	_marker_panel.reset_size()
	var under: Rect2 = marker.get_global_rect()
	var width: float = _marker_panel.size.x
	var screen_width: float = get_viewport_rect().size.x
	_marker_panel.global_position = Vector2(
		clampf(under.get_center().x - width / 2.0, 16.0, maxf(16.0, screen_width - width - 16.0)), HEIGHT + 6)


func hide_marker_panel() -> void:
	if _marker_panel != null:
		_marker_panel.queue_free()
		_marker_panel = null


## A marker for each Starting Condition [param run] holds for the next encounter: a placeholder
## hourglass until one is drawn.
func _show_markers(run: Run) -> void:
	hide_marker_panel()
	for child: Node in _markers.get_children():
		_markers.remove_child(child)
		child.queue_free()
	_marker_sentences.clear()
	for condition: StartingCondition in run.next_encounter_conditions():
		var sentence: String = StartingConditionText.for_next_encounter(condition)
		_marker_sentences.append(sentence)
		var marker: TextureRect = TextureRect.new()
		marker.texture = _hourglass()
		marker.custom_minimum_size = Vector2(16, 16) * ICON_SCALE
		marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		marker.mouse_filter = Control.MOUSE_FILTER_STOP
		marker.mouse_entered.connect(func() -> void:
			if marker.is_inside_tree() and not marker.is_queued_for_deletion():
				show_marker_panel(marker, sentence))
		marker.mouse_exited.connect(func() -> void:
			if marker.is_inside_tree() and not marker.is_queued_for_deletion():
				hide_marker_panel())
		_markers.add_child(marker)
	_markers_parchment.visible = not _marker_sentences.is_empty()


func stage_text() -> String:
	return _stage_name.text


func tier_text() -> String:
	return _tier.text


func gold_text() -> String:
	return _gold.text


## Whether each Heart is drawn full, left to right.
func hearts_shown() -> Array[bool]:
	var shown: Array[bool] = []
	for heart: Node in _hearts.get_children():
		shown.append((heart as TextureRect).texture.resource_path.ends_with("heart_full.png"))
	return shown


func button(text: String) -> Button:
	return _buttons.get(text, null) as Button


func _icon(icon_name: String) -> TextureRect:
	var made: TextureRect = TextureRect.new()
	made.texture = load(ICONS % icon_name) as Texture2D
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.custom_minimum_size = made.texture.get_size() * ICON_SCALE
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## [param content] on parchment as the Store's gold panel is, as tall as a button at least,
## casting its shadow.
func _on_parchment(content: Control) -> Control:
	var panel: PanelContainer = StoreLook.paper(Vector2(PARCHMENT_SIDE, 6))
	panel.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_child(content)
	return StoreLook.shadowed(panel, StoreLook.PAPER_RADIUS, 3.0)


func _text(font_size: int, color: Color, is_bold: bool) -> Label:
	var made: Label = Label.new()
	made.add_theme_font_size_override("font_size", font_size)
	made.add_theme_color_override("font_color", color)
	if is_bold:
		made.add_theme_font_override("font", UiText.bold())
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return made


## A button with its name in bold and its 16 × 16 icon, drawn at twice its size, to the
## right.
func _add_button(parent: Control, text: String, icon_name: String, on_press: Callable) -> void:
	var made: Button = Button.new()
	made.text = text
	made.icon = scaled_icon(icon_name)
	made.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	made.add_theme_font_override("font", UiText.bold())
	made.add_theme_constant_override("h_separation", 10)
	made.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	made.add_theme_font_size_override("font_size", 22)
	for state: String in ButtonShading.STATES:
		made.add_theme_stylebox_override(state, _plate(state))
	made.pressed.connect(on_press)
	parent.add_child(made)
	_buttons[text] = made


## A button's plate in the Steel Frame (game ADR 0066), with this bar's room at its sides.
func _plate(state: String) -> StyleBoxTexture:
	var made: StyleBoxTexture = SteelFrame.roomy_plate(BUTTON_FILL, state, BUTTON_HEIGHT).duplicate() as StyleBoxTexture
	made.content_margin_left = BUTTON_SIDE
	made.content_margin_right = BUTTON_SIDE
	return made


## The icon called [param icon_name] at twice its size with hard edges, for a Button, which
## draws its icon at the texture's own size. Never changes the loaded image.
static func scaled_icon(icon_name: String) -> Texture2D:
	var image: Image = (load(ICONS % icon_name) as Texture2D).get_image().duplicate() as Image
	image.resize(image.get_width() * ICON_SCALE, image.get_height() * ICON_SCALE, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)


## A placeholder hourglass, 16 by 16: a dark frame, pale glass, and sand settled at its foot.
static func _hourglass() -> Texture2D:
	var image: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	var wood: Color = Color("#8a5a32")
	var edge: Color = Color("#2a1f1a")
	var glass: Color = Color("#cfe3ea")
	var sand: Color = Color("#e2b45a")
	for x: int in range(2, 14):
		for y: int in [1, 2, 13, 14]:
			image.set_pixel(x, y, edge if y == 1 or y == 14 or x == 2 or x == 13 else wood)
	var half_widths: Array[int] = [5, 5, 4, 3, 1, 1, 3, 4, 5, 5]
	for row: int in half_widths.size():
		var y: int = row + 3
		var half: int = half_widths[row]
		for x: int in range(8 - half, 8 + half):
			var is_edge: bool = x == 8 - half or x == 7 + half
			var fill: Color = sand if y >= 10 or (y == 7 or y == 8) and x in [7, 8] else glass
			image.set_pixel(x, y, edge if is_edge else fill)
	return ImageTexture.create_from_image(image)
