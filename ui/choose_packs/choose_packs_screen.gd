class_name ChoosePacksScreen
extends Control
## Choose your Packs (game glossary, game ADR 0124, signed off from prototypes/choose_packs):
## the screen after Choose your Hero's Begin Run, where the Hero takes two Packs, one from each
## of two offers of three (PackOffers), which together are the run's first Deck. One Steel Rim
## window, Dither Shaded, centered over the Menu Backdrop and titled "Choose your Packs"
## through both offers. The three Packs offered stand side by side, each a PackFace, rising
## three blocks under the cursor; a click on one takes it, with nothing to confirm. Under them
## two slots shaped for a Pack fill as the Packs are taken, each taken Pack's name beside its
## slot: the first's to the left of the first slot, the second's to the right of the second.
## The taken Pack flies into its slot while the other two fade out and the next three fade in,
## and its name fades in. Once the second Pack's name has faded in, the screen holds for
## HOLD_SECONDS and the deckbuilder opens on the first Deck (RunFlow.take_pack()). There is no
## Back and nothing can be rerolled or passed over. Esc opens the Pause Menu, as on every run
## screen.
##
## The main menu's --choose-packs opens it on a new run of --run-seed=N (1 if not given) for
## the Named Hero --named-hero=<file in content/heroes/> names, Urza if none, with the Pack at
## place --picked=N (0 to 2) of the first offer taken; --screenshot=/absolute/path.png saves a
## picture and quits.
## Later (the Hints): its Hint. Later (milestone 36): locked Packs are never offered.

const FLAG: String = "--choose-packs"
const HERO_FLAG: String = "--named-hero="
const PICKED_FLAG: String = "--picked="
const TITLE: String = "Choose your Packs"
const PACK_GAP: int = 48
const ROW_GAP: int = 16
const TITLE_SIZE: int = 36
## A taken Pack's name beside its slot: as wide as the longest name needs, the same on both
## sides so that the slots stay centered.
const SLOT_NAME_WIDE: int = 320
const SLOT_NAME_GAP: int = 16
const TEXT: Color = SpoilsScreen.TEXT
## How long a taken Pack flies to its slot, the others fade out and the next fade in, and how
## long the screen holds once the second Pack's name has faded in.
const MOVE_SECONDS: float = 0.35
const FADE_SECONDS: float = 0.2
const HOLD_SECONDS: float = 0.6

## Whether the screen starts itself when it is ready. Tests begin it themselves.
var starts_itself: bool = true
## How the screen opens another scene. Tests replace it.
var navigate: Callable = func(scene: String) -> void: SceneFade.change_scene(get_tree(), scene)
## Whether a pick moves: the Pack flying to its slot, the offers fading, and the hold before the
## deckbuilder. Off, as in tests and pictures, a pick shows at once.
var plays_motion: bool = false
## The Pause Menu over the screen.
var run_pause: RunPause = null

## Whether the screen has led elsewhere, so the main menu's --choose-packs does not open it again.
static var has_left: bool = false

var _run: Run = null
var _row: HBoxContainer = null
var _cells: Array[PackCell] = []
var _slots: Array[PackSlot] = []
## The taken Packs' names, the first's left of its slot and the second's right of its own.
var _slot_names: Array[Label] = []
## Over the window, for a Pack flying to its slot.
var _overlay: Control = null
var _is_busy: bool = false


func _ready() -> void:
	if not starts_itself:
		return
	begin(RunFlow.run)
	var picture: String = EncounterScreen.screenshot_path(OS.get_cmdline_user_args())
	plays_motion = picture == ""
	EncounterScreen.save_picture_and_quit(self, picture)


## Builds the screen on what [param run]'s Choose your Packs offers, and the Packs it has taken.
func begin(run: Run) -> void:
	_run = run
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
	column.add_child(_text(TITLE, TITLE_SIZE))
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", PACK_GAP)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	# The row keeps its size once both are taken, so the window never moves.
	_row.custom_minimum_size = Vector2(PackFace.whole_size().x * 3 + PACK_GAP * 2, PackFace.whole_size().y + PackCell.LIFT)
	column.add_child(_row)
	column.add_child(_slot_row())
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	var taken: Array[Pack] = run.pack_offers.taken()
	for index: int in _slots.size():
		_slots[index].show_pack(taken[index] if index < taken.size() else null)
		_show_slot_name(index, false)
	_show_offer(false)
	run_pause = RunPause.over(self, _leave, GameSettings.PATH if starts_itself else "")


## The new run the main menu's --choose-packs begins, as [param arguments] name it.
static func debug_run_from(arguments: PackedStringArray) -> Run:
	var run_seed: int = 1
	var hero: NamedHero = ContentHeroes.urza()
	for argument: String in arguments:
		if argument.begins_with("--run-seed="):
			run_seed = int(argument.trim_prefix("--run-seed="))
		elif argument.begins_with(HERO_FLAG):
			var named: NamedHero = ContentHeroes.named(argument.trim_prefix(HERO_FLAG))
			if named != null:
				hero = named
	return Run.begin(run_seed, hero)


## Takes the Pack at the place --picked=N among [param arguments] names in the first offer, if
## it names one.
static func take_as_named(arguments: PackedStringArray) -> void:
	for argument: String in arguments:
		if argument.begins_with(PICKED_FLAG):
			RunFlow.take_pack(clampi(int(argument.trim_prefix(PICKED_FLAG)), 0, PackOffers.PER_OFFER - 1))


## The Packs offered on the screen, left to right: none once both are taken.
func offered() -> Array[Pack]:
	var packs: Array[Pack] = []
	for cell: PackCell in _cells:
		packs.append(cell.face.pack)
	return packs


## The Pack offered at [param place], which a click takes.
func pack_at(place: int) -> Control:
	return _cells[place]


## The two slots under the offer, each with the name of the Pack taken into it beside it.
func _slot_row() -> HBoxContainer:
	var slots: HBoxContainer = HBoxContainer.new()
	slots.add_theme_constant_override("separation", SLOT_NAME_GAP)
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	for index: int in PackOffers.OFFERS:
		var slot: PackSlot = PackSlot.new()
		var label: Label = _text("", PackFace.NAME_SIZE)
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
	return slots


## The row of the Packs on offer now, faded in when [param fades].
func _show_offer(fades: bool) -> void:
	for child: Node in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	_cells.clear()
	var offer: Array[Pack] = _run.pack_offers.offer()
	for place: int in offer.size():
		var cell: PackCell = PackCell.of(offer[place])
		cell.mouse_entered.connect(func() -> void: _hover(cell, true))
		cell.mouse_exited.connect(func() -> void: _hover(cell, false))
		cell.gui_input.connect(func(event: InputEvent) -> void:
			var press: InputEventMouseButton = event as InputEventMouseButton
			if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
				_take(place))
		_row.add_child(cell)
		_cells.append(cell)
		if fades:
			cell.modulate.a = 0.0
			create_tween().tween_property(cell, "modulate:a", 1.0, FADE_SECONDS)


func _hover(cell: PackCell, is_over: bool) -> void:
	if _is_busy:
		return
	if not plays_motion:
		cell.lift = 1.0 if is_over else 0.0
		return
	var tween: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(cell, "lift", 1.0 if is_over else 0.0, HoverEase.TIME)


## Takes the Pack at [param place] in the offer: it goes into the next slot and the next offer
## follows at once, or after the second, the deckbuilder opens on the first Deck.
func _take(place: int) -> void:
	if _is_busy or not _run.is_choosing_packs():
		return
	var index: int = _run.pack_offers.taken().size()
	var pack: Pack = _run.pack_offers.offer()[place]
	var next: RunFlow.Screen = RunFlow.take_pack(place)
	if not plays_motion:
		_slots[index].show_pack(pack)
		_show_slot_name(index, false)
		_show_offer(false)
		if next != RunFlow.Screen.NONE:
			_leave(Screens.scene(next))
		return
	_is_busy = true
	var cell: PackCell = _cells[place]
	var flier: PackFace = PackFace.of(pack)
	_overlay.add_child(flier)
	flier.global_position = cell.face.global_position
	cell.face.visible = false
	cell.queue_redraw()
	var tween: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(flier, "global_position", _slots[index].face_position(), MOVE_SECONDS)
	tween.tween_property(flier, "scale", Vector2(PackSlot.MINI, PackSlot.MINI), MOVE_SECONDS)
	for other: PackCell in _cells:
		if other != cell:
			tween.tween_property(other, "modulate:a", 0.0, FADE_SECONDS)
	await tween.finished
	flier.queue_free()
	_slots[index].show_pack(pack)
	_show_slot_name(index, true)
	_show_offer(true)
	if next == RunFlow.Screen.NONE:
		_is_busy = false
		return
	await get_tree().create_timer(FADE_SECONDS + HOLD_SECONDS).timeout
	while run_pause.is_open():
		await get_tree().process_frame
	# The Pause Menu's Quit may have left the run meanwhile.
	if RunFlow.run == _run and RunFlow.is_editing:
		_leave(Screens.scene(next))


## Opens [param scene], the screen's work done.
func _leave(scene: String) -> void:
	has_left = true
	navigate.call(scene)


## Shows the name of the Pack taken into slot [param index] beside it, or nothing while the
## slot is empty; faded in when [param fades], as the next offer is.
func _show_slot_name(index: int, fades: bool) -> void:
	var taken: Array[Pack] = _run.pack_offers.taken()
	var label: Label = _slot_names[index]
	label.text = taken[index].name if index < taken.size() else ""
	label.modulate.a = 0.0 if fades else 1.0
	if fades:
		create_tween().tween_property(label, "modulate:a", 1.0, FADE_SECONDS)


func _text(words: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT)
	label.add_theme_font_override("font", UiText.bold())
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
