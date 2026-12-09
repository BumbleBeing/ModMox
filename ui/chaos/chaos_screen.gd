class_name ChaosScreen
extends Control
## A Chaos Node's scene (milestone 27, signed off as prototypes/chaos_node/): opened on arriving
## at a Chaos Node that holds a Dilemma, on the Stage's ground, the Stage Map's Run Bar across
## the top. Under it the Dilemma stands on the Workshop's rimmed pane, a margin in from the
## screen's edges: its picture at the left in a set-in frame, card art cropped around its focus
## point or a breathing Portrait (The Doppelganger's the Hero's own, flipped and darkened,
## breathing at half their Breath Rate), and its title and words at the picture's right. Its
## Choices are Steel Frame buttons in a column, centered in the room under the picture, each
## with its words at the top over its Odds Bar (game ADR 0129, chosen from a prototype on the
## branch prototype/chaos-outcomes), set in a dark tray: a part for each way it may fall, as wide as
## its odds and tinted by what it brings, with its odds when it is left to chance and an icon
## and a word or two for each Consequence. One that cannot be taken is off, all of it dimmed.
##
## A click on a Choice that can be taken makes it. One that leaves its Consequences to chance
## first holds a beat, the chosen Choice glowing in one pulse while the others dim to a third.
## Then its Consequences apply at once, the Run Bar's gold counting to its new amount and its
## Hearts changing, and what it brought crossfades in over what was on the pane: the words telling
## what happened, the fall's own picture where it has one, any Item gained as the Satchel writes
## its entry, the faces of the cards it touched, and one button reading the Choice's own word for
## it, which returns to the Stage Map, or after a Choice that fights a Unique Villain opens the
## Deckbox against it. Nothing takes a click or a key until the crossfade is over. A Choice that
## needs a card opens the Collection Window, and closing it leaves the Dilemma unanswered.
##
## The Run Bar's Satchel opens over the scene; its Deckbox is off until a Choice is made, unless
## the Dilemma offers a Unique Villain's encounter (ADR 0110), and closes back here.
##
## --chaos opens the Chaos Node of a debug run (--run-seed=N, --stage=red, --tier=N as the
## Stage Map takes them), walked onto through its encounters, each counted as won; --dilemma=
## <file name in content/dilemmas/> puts that Dilemma there; --choose=N makes the Nth Choice; and
## --screenshot=/absolute/path.png saves a picture and quits.

const FLAG: String = "--chaos"
const DILEMMA_FLAG: String = "--dilemma="
const CHOOSE_FLAG: String = "--choose="
## How long a roll is out before it falls, one pulse of the chosen Choice, and how long the
## crossfade takes, at Blazing.
const ROLL_SECONDS: float = 0.4
const FADE_SECONDS: float = 0.25
const ROLL_GLOW: Color = Color(1.35, 1.35, 1.35)
const ROLL_DIM: float = 0.3
const SCREEN: Vector2 = Vector2(1920, 1080)
## Where the Dilemma stands: under the Run Bar, a margin in from every edge of the screen.
const MARGIN: Vector2 = Vector2(240, 32)
const PAD: int = 40
const TITLE_SIZE: int = 44
const WORDS_SIZE: int = 28
const CHOICE_SIZE: int = 24
const GAP: int = 24
## The room round the Choices, and between them: less than GAP, so that three Choices with their
## Odds Bars fit under the picture.
const CHOICES_GAP: int = 4
const CHOICE_SPACING: int = 8
const COLUMN_BUTTON: int = 900
const ANSWER_BUTTON: int = 360
const BUTTON_SIDE_PAD: int = 24
const BUTTON_TOP_PAD: int = 12
const BUTTON_FOOT_PAD: int = 20
## A Choice's button keeps less room over its words and under its Odds Bar.
const CHOICE_TOP_PAD: int = 4
const CHOICE_FOOT_PAD: int = 14
const TEXT: Color = StoreLook.TEXT
## The Odds Bar: its words and icons, its tray (the picture frame's ground and edge), the gap
## between its parts, and each Tone's words, edge and fill.
const ODDS_SIZE: int = 20
const CHIP_SIZE: int = 18
const CHIP_ICON: int = 32
## A fight's chip shows the Elite Encounter's Node icon.
const FIGHT_ICON: String = "res://ui/sprites/map_nodes/elite_encounter.png"
const TRAY_PAD: int = 3
const TRAY_PAD_TOP: int = 2
const TRAY_RADIUS: int = 6
const TRAY_LIGHT: Color = Color(1, 1, 1, 0.12)
const PART_GAP: int = 4
const TONE_WORDS: Dictionary[OddsBar.Tone, Color] = {
	OddsBar.Tone.GOOD: Color("#8fd47a"), OddsBar.Tone.BAD: Color("#ff6b61"), OddsBar.Tone.MIXED: Color("#e8c15a"),
	OddsBar.Tone.NEUTRAL: Color8(154, 163, 181), OddsBar.Tone.FIGHT: Color("#c9a2ff"),
}
const TONE_FILL: Dictionary[OddsBar.Tone, Color] = {
	OddsBar.Tone.GOOD: Color("#34502f"), OddsBar.Tone.BAD: Color("#5e2a28"), OddsBar.Tone.MIXED: Color("#5a4a22"),
	OddsBar.Tone.NEUTRAL: Color("#34373e"), OddsBar.Tone.FIGHT: Color("#43305e"),
}
## The picture's set-in frame: the Satchel's slot ground and edge.
const FRAME_GROUND: Color = Color("#221c1c")
const FRAME_EDGE: Color = Color("#14171c")
const FRAME_WIDTH: int = 4
## The frame's corners are rounded this much, in hard pixels, and hide the picture's corners.
const FRAME_RADIUS: int = 24
const ART_BOX: Vector2 = Vector2(720, 526)
const PORTRAIT_SIDE: int = 512
## The Doppelganger breathes at this share of the Hero's Breath Rate, darkened so.
const DOPPELGANGER_RATE: float = 0.5
const DOPPELGANGER_SHADE: Color = Color(0.44, 0.42, 0.54)
## The starting life a breath is measured against; the Portrait is never hurt here.
const LIFE: int = 20
## A touched card's face, and the band across it.
const TOUCHED_HEIGHT: float = 300.0
const LOST_DIM: Color = Color(0.45, 0.45, 0.45)
const STATUS_WORDS: Dictionary[String, String] = {
	ChaosVisit.LOST: "Lost", ChaosVisit.HEXED: "Hexed", ChaosVisit.MODIFIED: "Modified", ChaosVisit.GAINED: "Gained",
}
const STATUS_BAND: Color = Color(0.078, 0.09, 0.11, 0.85)
const STATUS_BAND_HEIGHT: float = 52.0
const STATUS_SIZE: int = 32

## Whether a Chaos Node's scene has been left, so the --chaos flag opens it only once.
static var has_left: bool = false

var starts_itself: bool = true
var navigate: Callable = func(scene: String) -> void: SceneFade.change_scene(get_tree(), scene)
var is_paced: bool = false
var game_speed: GameSpeed.Speed = GameSpeed.Speed.NORMAL
var run_pause: RunPause = null

var _run: Run = null
var _bar: RunBar = null
var _holder: Control = null
var _content: Control = null
var _satchel: SatchelWindow = null
var _window: CollectionWindow = null
var _choice_buttons: Array[Button] = []
var _answer_button: Button = null
var _title: Label = null
var _words: Label = null
var _portrait: BreathingPortrait = null
var _breath: Breath = null
## Whether a Choice is being made: its beat and crossfade are under way, and nothing takes a
## click or a key.
var _is_busy: bool = false


func _ready() -> void:
	if not starts_itself:
		return
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var picture: String = EncounterScreen.screenshot_path(arguments)
	is_paced = picture == ""
	game_speed = GameSettings.load_from(GameSettings.PATH).game_speed
	if RunFlow.run == null:
		RunFlow.start(StageMapScreen.debug_run_from(arguments))
		RunFlow.finish_intro()
		walk_to_chaos(RunFlow.run, arguments)
		RunFlow.arrive()
	begin(RunFlow.run)
	for argument: String in arguments:
		if argument.begins_with(CHOOSE_FLAG):
			var index: int = int(argument.trim_prefix(CHOOSE_FLAG)) - 1
			if index >= 0 and index < _choice_buttons.size():
				await choose(index)
	EncounterScreen.save_picture_and_quit(self, picture)


## Walks the Hero of [param run] onto the nearest Chaos Node it can reach, each encounter on the
## way counted as won and a Trove's first Item taken, as the --chaos flag asks; with --dilemma=
## among [param arguments], that Dilemma alone is drawn there.
static func walk_to_chaos(run: Run, arguments: PackedStringArray) -> void:
	for argument: String in arguments:
		if argument.begins_with(DILEMMA_FLAG):
			var path: String = ContentDilemmas.FOLDER + argument.trim_prefix(DILEMMA_FLAG).trim_suffix(".tres") + ".tres"
			if ResourceLoader.exists(path):
				run.dilemmas = [load(path) as Dilemma]
	var visit: StageVisit = run.stage_visit
	for step: int in 60:
		if visit.node().kind == StageMap.Kind.CHAOS:
			return
		if visit.must_play():
			run.record_encounter(true)
			continue
		if visit.must_take():
			run.take_from_trove(0)
			continue
		var next: int = -1
		for id: int in visit.choices():
			if visit.map.leads_to(id, StageMap.Kind.CHAOS):
				next = id
				break
		if next == -1:
			return
		run.move_to(next)


## Shows the Dilemma of the Chaos Node [param run]'s Hero stands on, as it was left.
func begin(run: Run) -> void:
	_run = run
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(StageIntro.ground_panel(run.stage_visit.stage))
	_holder = Control.new()
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_bar = RunBar.new()
	_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(_bar)
	_bar.show_run(run)
	_bar.deckbox_pressed.connect(_open_deckbox)
	_satchel = SatchelWindow.over(self, run)
	_satchel.use_pace(is_paced, game_speed)
	# A card a Choice touched reads differently once a Mod goes on it.
	_satchel.mod_applied.connect(func(_card: DeckbuilderCard) -> void: _rebuild())
	_bar.satchel_pressed.connect(_satchel.open)
	run_pause = RunPause.over(self, func(scene: String) -> void: navigate.call(scene),
		GameSettings.PATH if starts_itself else "")
	run_pause.escape_first = _close_first
	_rebuild()


func _process(delta: float) -> void:
	if _portrait != null and _breath != null:
		_breath.advance(delta, LIFE, LIFE)
		_portrait.show_growth(_breath.growth())


func bar() -> RunBar:
	return _bar


## The Choices' buttons, in the Dilemma's order, while it is unanswered; none after.
func choice_buttons() -> Array[Button]:
	return _choice_buttons.duplicate()


## The one button under what happened once a Choice is made, or null before.
func answer_button() -> Button:
	return _answer_button


func title_text() -> String:
	return _title.text


## The words on the pane: the Dilemma's, or after a Choice, what happened.
func words_text() -> String:
	return _words.text


func collection_window() -> CollectionWindow:
	return _window


func satchel() -> SatchelWindow:
	return _satchel


## Makes the Choice at [param index], as a click on its button does: a Choice that needs a card
## opens the Collection Window instead, and one that cannot be taken does nothing.
func choose(index: int) -> void:
	var visit: ChaosVisit = _run.chaos_visit()
	if _is_busy or visit == null or not visit.is_unanswered() or not _run.is_choice_on(visit.dilemma, index):
		return
	var needed: Consequence = _run.pick_needed(index)
	if needed != null:
		_open_pick(needed, index)
		return
	await _make(index, null)


## The one button under what happened: back to the Stage Map, or into the Deckbox against the
## Unique Villain a Choice fights.
func finish() -> void:
	if _is_busy:
		return
	has_left = true
	navigate.call(Screens.scene(RunFlow.finish_dilemma()))


func _make(index: int, picked: DeckbuilderCard) -> void:
	_is_busy = true
	var visit: ChaosVisit = _run.chaos_visit()
	if visit.dilemma.choices[index].is_left_to_chance() and is_paced:
		await _roll(index)
	var gold_before: int = _run.gold
	var refusal: String = RunFlow.choose(index, picked)
	assert(refusal == "", refusal)
	_bar.show_run(_run)
	_count_gold(gold_before)
	await _crossfade_rebuild()
	_is_busy = false


func _open_deckbox() -> void:
	if _is_busy or _run.is_deckbox_shut():
		return
	has_left = true
	navigate.call(Screens.scene(RunFlow.open_deckbox(RunFlow.Screen.CHAOS)))


## Opens the Collection Window for a Choice that needs a card: picking one makes the Choice at
## [param index] with it, and closing it leaves the Dilemma unanswered.
func _open_pick(needed: Consequence, index: int) -> void:
	var use: CollectionWindow.Use = CollectionWindow.Use.LOSE
	if needed.kind == Consequence.Kind.MOD_ON_CARD:
		use = CollectionWindow.Use.HEX
	var ease: float = GameSpeed.seconds(Pacing.EASE_SECONDS, game_speed) if is_paced else 0.0
	_window = CollectionWindow.for_pick(self, _run, ease, use, func(card: DeckbuilderCard) -> bool:
		return _run.can_pick(needed, card))
	_window.picked.connect(func(card: DeckbuilderCard) -> void: _make(index, card))
	_window.closed.connect(func() -> void: _window = null)


## What Escape does before the Pause Menu opens: closes the Satchel or the Collection Window, and
## says whether it did.
func _close_first() -> bool:
	if _satchel.is_open():
		_satchel.close()
	elif _window != null:
		_window.close()
	else:
		return false
	return true


func _rebuild() -> void:
	for child: Node in _holder.get_children():
		_holder.remove_child(child)
		child.queue_free()
	_portrait = null
	_breath = null
	_choice_buttons = []
	_answer_button = null
	var visit: ChaosVisit = _run.chaos_visit()
	var fall: DilemmaFall = visit.chosen_fall()
	var place: Rect2 = Rect2(Vector2(MARGIN.x, RunBar.HEIGHT + MARGIN.y),
		Vector2(SCREEN.x - MARGIN.x * 2, SCREEN.y - RunBar.HEIGHT - MARGIN.y * 2))
	var pane: PanelContainer = _pane()
	pane.position = place.position
	pane.size = place.size
	pane.custom_minimum_size = place.size
	_holder.add_child(pane)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", GAP)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.add_child(column)
	_content = column
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", PAD)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var framed: Control = _framed_picture(visit, fall)
	framed.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(framed)
	var told: VBoxContainer = VBoxContainer.new()
	told.add_theme_constant_override("separation", GAP)
	told.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	told.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(told)
	_title = _text(visit.dilemma.title, TITLE_SIZE, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	told.add_child(_title)
	_words = _wrapped(visit.words() if fall == null else visit.told(), WORDS_SIZE, false)
	told.add_child(_words)
	if fall != null:
		var told_width: float = place.size.x - PAD * 3 - ART_BOX.x - FRAME_WIDTH * 2
		for item: Resource in visit.items_gained:
			told.add_child(_gained_entry(SatchelEntries.entry_of(item), told_width))
		if not visit.touched.is_empty():
			told.add_child(_touched_faces(visit.touched))
	column.add_child(_spacer())
	if fall == null:
		column.add_theme_constant_override("separation", CHOICES_GAP)
		column.add_child(_choices(visit))
	else:
		_answer_button = _button(fall.button, ANSWER_BUTTON)
		_answer_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_answer_button.pressed.connect(finish)
		column.add_child(_answer_button)
	column.add_child(_spacer())
	_bar.show_run(_run)
	var deckbox: Button = _bar.button(RunBar.DECKBOX)
	if deckbox != null:
		deckbox.disabled = _run.is_deckbox_shut()


## The Workshop's rimmed pane, PAD in from its edges.
func _pane() -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var paint: Callable = func() -> void:
		var height: int = maxi(int(made.size.y), 64)
		if made.get_meta(&"painted_height", -1) == height:
			return
		made.set_meta(&"painted_height", height)
		var plate: StyleBoxTexture = WindowLook.plate(height).duplicate() as StyleBoxTexture
		plate.set_content_margin_all(PAD)
		made.add_theme_stylebox_override("panel", plate)
	paint.call()
	made.resized.connect(paint)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


func _spacer() -> Control:
	var made: Control = Control.new()
	made.size_flags_vertical = Control.SIZE_EXPAND_FILL
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## The picture in its set-in frame: the fall's own where it has one, otherwise the Dilemma's; a
## card's art cropped to its box, or a breathing Portrait in a square. The frame's corners are
## rounded by FRAME_RADIUS: the picture is clipped to its shape and its edge drawn back over it,
## so the rounding hides the picture's corners.
func _framed_picture(visit: ChaosVisit, fall: DilemmaFall) -> Control:
	var art: String = visit.dilemma.art
	var villain: Villain = visit.dilemma.portrait
	if fall != null and fall.has_picture():
		art = fall.art
		villain = fall.portrait
	var is_art: bool = art != "" or villain == null
	var inside: Vector2 = ART_BOX if is_art else Vector2(PORTRAIT_SIDE, PORTRAIT_SIDE)
	var frame: Panel = Panel.new()
	frame.custom_minimum_size = inside + Vector2.ONE * FRAME_WIDTH * 2
	var plate: StyleBoxTexture = DitherShading.plate(FRAME_GROUND, FRAME_GROUND, FRAME_EDGE, FRAME_RADIUS, FRAME_WIDTH, 0,
		int(frame.custom_minimum_size.y))
	frame.add_theme_stylebox_override("panel", plate)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge: Panel = Panel.new()
	edge.add_theme_stylebox_override("panel", DitherShading.ring_round(plate, FRAME_WIDTH, FRAME_EDGE))
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_art:
		var shown: TextureRect = TextureRect.new()
		shown.texture = ArtLibrary.shared().cropped(ArtLibrary.card_key(art), ART_BOX)
		shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shown.stretch_mode = TextureRect.STRETCH_SCALE
		shown.position = Vector2.ONE * FRAME_WIDTH
		shown.size = ART_BOX
		shown.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(shown)
		frame.add_child(edge)
		return frame
	var square: Control = Control.new()
	square.position = Vector2.ONE * FRAME_WIDTH
	square.size = inside
	square.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(square)
	frame.add_child(edge)
	var texture: Texture2D = _run.hero.portrait if villain.copies_hero else villain.sprite
	_portrait = BreathingPortrait.new(Rect2(Vector2.ZERO, Vector2(PORTRAIT_SIDE, PORTRAIT_SIDE)))
	_portrait.set_texture(texture)
	square.add_child(_portrait)
	var values: BreathValues = BreathValues.load_from()
	var key: String = BreathValues.key_of(texture)
	var rate: float = values.rate_of(key)
	if villain.copies_hero:
		rate *= DOPPELGANGER_RATE
		_portrait.picture().flip_h = true
		_portrait.picture().modulate = DOPPELGANGER_SHADE
	_breath = Breath.new(rate, values.intensity_of(key))
	_breath.phase = 0.25
	return frame


## The Choices in a column, in the Dilemma's order, each COLUMN_BUTTON wide with its words over
## its Odds Bar; one that cannot be taken is off, all of it dimmed.
func _choices(visit: ChaosVisit) -> Control:
	var holder: VBoxContainer = VBoxContainer.new()
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_theme_constant_override("separation", CHOICE_SPACING)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in visit.dilemma.choices.size():
		var choice: DilemmaChoice = visit.dilemma.choices[index]
		var made: Button = _button(choice.words, COLUMN_BUTTON, _odds_bar(OddsBar.parts_of(choice, visit.tier)))
		made.disabled = not _run.is_choice_on(visit.dilemma, index)
		made.pressed.connect(choose.bind(index))
		if made.disabled:
			for child: Node in made.get_children():
				(child as CanvasItem).modulate = Color(1, 1, 1, 0.5)
		made.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_choice_buttons.append(made)
		holder.add_child(made)
	return holder


## A button in the Steel Frame, [param words] on it in bold, as tall as they need, over
## [param under] when there is one (a Choice's Odds Bar).
func _button(words: String, width: float, under: Control = null) -> Button:
	var made: Button = Button.new()
	made.focus_mode = Control.FOCUS_NONE
	made.custom_minimum_size = Vector2(width, 0)
	made.set_meta(&"words", words)
	var pad: MarginContainer = MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", BUTTON_SIDE_PAD)
	pad.add_theme_constant_override("margin_right", BUTTON_SIDE_PAD)
	pad.add_theme_constant_override("margin_top", BUTTON_TOP_PAD if under == null else CHOICE_TOP_PAD)
	pad.add_theme_constant_override("margin_bottom", BUTTON_FOOT_PAD if under == null else CHOICE_FOOT_PAD)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	made.add_child(pad)
	var label: Label = _wrapped(words, CHOICE_SIZE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if under == null:
		pad.add_child(label)
	else:
		var stack: VBoxContainer = VBoxContainer.new()
		stack.add_theme_constant_override("separation", PART_GAP)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(label)
		stack.add_child(under)
		pad.add_child(stack)
	var fit: Callable = func() -> void:
		made.custom_minimum_size = Vector2(width, pad.get_combined_minimum_size().y)
	pad.minimum_size_changed.connect(fit)
	fit.call()
	SteelFrame.frame_as_sized(made, RunBar.BUTTON_FILL)
	return made


## A Choice's Odds Bar (game ADR 0129), from its [param parts], in a dark tray: the picture
## frame's ground and edge, a faint light along its foot. Nothing in it takes the mouse.
func _odds_bar(parts: Array[OddsBar.Part]) -> PanelContainer:
	var tray: PanelContainer = PanelContainer.new()
	var look: StyleBoxFlat = StyleBoxFlat.new()
	look.bg_color = FRAME_GROUND
	look.border_color = FRAME_EDGE
	look.set_border_width_all(2)
	look.set_corner_radius_all(TRAY_RADIUS)
	look.set_content_margin_all(TRAY_PAD)
	look.content_margin_top = TRAY_PAD_TOP
	look.content_margin_bottom = TRAY_PAD_TOP
	look.shadow_color = TRAY_LIGHT
	look.shadow_size = 1
	look.shadow_offset = Vector2(0, 1)
	tray.add_theme_stylebox_override("panel", look)
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", PART_GAP)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.add_child(bar)
	for part: OddsBar.Part in parts:
		bar.add_child(_odds_part(part))
	return tray


## One way a Choice may fall, as wide as its odds and tinted by what it brings: its odds when
## the Choice is left to chance, then a chip for each Consequence.
func _odds_part(part: OddsBar.Part) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	var look: StyleBoxFlat = StyleBoxFlat.new()
	look.bg_color = TONE_FILL[part.tone]
	look.border_color = TONE_WORDS[part.tone].darkened(0.25)
	look.set_border_width_all(2)
	look.set_corner_radius_all(4)
	look.content_margin_left = 8
	look.content_margin_right = 8
	made.add_theme_stylebox_override("panel", look)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.size_flags_stretch_ratio = float(part.odds)
	made.clip_contents = true
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inside: HBoxContainer = HBoxContainer.new()
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_theme_constant_override("separation", 8)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_child(inside)
	if part.shows_odds:
		inside.add_child(_tinted("%d%%" % part.odds, ODDS_SIZE, TONE_WORDS[part.tone]))
	for chip: OddsBar.Chip in part.chips:
		var icon: Control = _chip_icon(chip)
		if icon != null:
			icon.custom_minimum_size = Vector2(CHIP_ICON, CHIP_ICON)
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inside.add_child(icon)
		inside.add_child(_tinted(chip.words, CHIP_SIZE, TONE_WORDS[chip.tone]))
	return made


## [param chip]'s icon, CHIP_ICON square at a whole multiple of its pixels: a Mod's cog in its
## Rarity's color, an Armor's icon, a Potion on its Rarity's plate, or the Look's own; none for
## nothing.
func _chip_icon(chip: OddsBar.Chip) -> Control:
	if chip.item is Mod:
		return ModIcon.still((chip.item as Mod).rarity)
	if chip.item is Armor:
		return _pixel_icon((chip.item as Armor).icon)
	if chip.item is MmCardDefinition:
		var potion: MmCardDefinition = chip.item as MmCardDefinition
		return PotionArt.new(potion.resource_path.get_file().get_basename(), CHIP_ICON, true, potion.rarity)
	match chip.look:
		OddsBar.Look.GOLD:
			return _pixel_icon(load(RunBar.ICONS % "gold_coin") as Texture2D)
		OddsBar.Look.HEART:
			return _pixel_icon(load(RunBar.ICONS % "heart_full") as Texture2D)
		OddsBar.Look.CARD:
			return _pixel_icon(load(RunBar.ICONS % "deckbox") as Texture2D)
		OddsBar.Look.ITEM:
			return _pixel_icon(load(RunBar.ICONS % "satchel") as Texture2D)
		OddsBar.Look.NEXT_ENCOUNTER:
			return _pixel_icon(RunBar.hourglass())
		OddsBar.Look.FIGHT:
			return _pixel_icon(load(FIGHT_ICON) as Texture2D)
	return null


func _pixel_icon(texture: Texture2D) -> TextureRect:
	var made: TextureRect = TextureRect.new()
	made.texture = texture
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return made


func _tinted(written: String, font_size: int, color: Color) -> Label:
	var made: Label = StoreLook.text(written, font_size, color, true)
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return made


## An Item gained, on parchment as the Satchel writes its entry: its picture, then its name, its
## type line and what it does.
func _gained_entry(entry: SatchelEntry, entry_width: float) -> Control:
	var panel: PanelContainer = StoreLook.paper(Vector2(14, 12))
	panel.custom_minimum_size = Vector2(entry_width, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var tile: Control = Control.new()
	tile.custom_minimum_size = Vector2(SatchelLook.TILE_SIDE, SatchelLook.TILE_SIDE)
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if entry.potion != null:
		tile.add_child(PotionArt.new(entry.potion.resource_path.get_file().get_basename(), SatchelLook.TILE_SIDE,
			false, entry.potion.rarity))
	elif entry.mod != null:
		var icon: TextureRect = ModIcon.still(entry.mod.rarity)
		icon.position = Vector2(SatchelLook.ICON_SCALE, SatchelLook.ICON_SCALE)
		icon.size = Vector2(SatchelLook.ICON_SIDE, SatchelLook.ICON_SIDE)
		tile.add_child(icon)
	elif entry.armor != null:
		var icon: TextureRect = TextureRect.new()
		icon.texture = entry.armor.icon
		icon.position = Vector2(SatchelLook.ICON_SCALE, SatchelLook.ICON_SCALE)
		icon.size = Vector2(SatchelLook.ICON_SIDE, SatchelLook.ICON_SIDE)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.add_child(icon)
	row.add_child(tile)
	var writing: VBoxContainer = VBoxContainer.new()
	writing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	writing.add_theme_constant_override("separation", 2)
	writing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var width: float = entry_width - 28 - SatchelLook.TILE_SIDE - 14
	writing.add_child(StoreLook.wrapped(entry.name, 24, StoreLook.INK, true, width))
	writing.add_child(StoreLook.wrapped(entry.type_line, 18, StoreLook.INK_MUTED, false, width))
	for line: String in entry.lines:
		writing.add_child(StoreLook.words(line, 18, StoreLook.INK, width))
	row.add_child(writing)
	return panel


## The faces of the cards a Choice touched, side by side and centered under the words, each
## with what befell it on a band across its middle, a lost one dimmed and its band not.
func _touched_faces(touched: Array[Dictionary]) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card_size: Vector2 = Vector2(roundf(TOUCHED_HEIGHT * CardGeometry.ASPECT), TOUCHED_HEIGHT)
	for each: Dictionary in touched:
		var holder: Control = Control.new()
		holder.custom_minimum_size = card_size
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var face: CardFace = DeckbuilderFace.make(each["card"] as DeckbuilderCard, TOUCHED_HEIGHT)
		if str(each["what"]) == ChaosVisit.LOST:
			face.modulate = LOST_DIM
		holder.add_child(face)
		holder.add_child(_status_band(STATUS_WORDS[str(each["what"])]))
		row.add_child(holder)
	return row


func _status_band(word: String) -> PanelContainer:
	var band: PanelContainer = PanelContainer.new()
	var look: StyleBoxFlat = StyleBoxFlat.new()
	look.bg_color = STATUS_BAND
	band.add_theme_stylebox_override("panel", look)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.anchor_left = 0.0
	band.anchor_right = 1.0
	band.anchor_top = 0.5
	band.anchor_bottom = 0.5
	band.offset_top = -STATUS_BAND_HEIGHT / 2.0
	band.offset_bottom = STATUS_BAND_HEIGHT / 2.0
	var label: Label = _text(word, STATUS_SIZE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	band.add_child(label)
	return band


## Builds the pane again, what was on it fading out over the new as that fades in, both over
## FADE_SECONDS at the Game Speed; at once when not paced.
func _crossfade_rebuild() -> void:
	var old: Control = _content
	var place: Rect2 = old.get_global_rect()
	var pane: Control = old.get_parent() as Control
	pane.remove_child(old)
	_rebuild()
	if not is_paced:
		old.queue_free()
		return
	add_child(old)
	move_child(old, _holder.get_index() + 1)
	old.position = place.position
	old.size = place.size
	old.propagate_call("set_mouse_filter", [Control.MOUSE_FILTER_IGNORE])
	_content.modulate.a = 0.0
	var seconds: float = GameSpeed.seconds(FADE_SECONDS, game_speed)
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(old, "modulate:a", 0.0, seconds)
	tween.tween_property(_content, "modulate:a", 1.0, seconds)
	await tween.finished
	old.queue_free()


## While a roll is out: the chosen Choice glows in one pulse and the others dim, for
## ROLL_SECONDS at the Game Speed.
func _roll(index: int) -> void:
	var half: float = GameSpeed.seconds(ROLL_SECONDS, game_speed) / 2.0
	for other: int in _choice_buttons.size():
		var button: Button = _choice_buttons[other]
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if other != index:
			button.create_tween().tween_property(button, "modulate:a", ROLL_DIM, half)
	var chosen: Button = _choice_buttons[index]
	var pulse: Tween = chosen.create_tween().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(chosen, "modulate", ROLL_GLOW, half)
	pulse.tween_property(chosen, "modulate", Color.WHITE, half)
	await pulse.finished


## The Run Bar's gold counted from [param before] to what is held now, as the Store counts it.
func _count_gold(before: int) -> void:
	if not is_paced or before == _run.gold:
		return
	_bar.count_gold_from(before, _run.gold, GameSpeed.seconds(StoreLook.COUNT_SECONDS, game_speed))


func _text(written: String, font_size: int, is_bold: bool) -> Label:
	var made: Label = StoreLook.text(written, font_size, TEXT, is_bold)
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


func _wrapped(written: String, font_size: int, is_bold: bool) -> Label:
	var made: Label = _text(written, font_size, is_bold)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.custom_minimum_size = Vector2(1, 0)
	return made
