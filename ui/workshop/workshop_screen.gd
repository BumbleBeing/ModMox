class_name WorkshopScreen
extends Control
## The Workshop (game glossary; milestone 25, ADRs 0029, 0070 and 0071, signed off as
## prototypes/workshop_screen/): a full screen of its own on the Stage Intro's ground, opened on
## arriving at a Workshop's Node and again from the Stage Map by a click on that Node, as it
## was left, until the Hero moves on. The Store's pane across the top holds "Workshop" at its
## left and the gold panel, Satchel, Deckbox and Leave at its right. Under it one pane holds
## the four Mods as tall tags in a row, cheapest first, each with its Mod Icon, name, type line,
## words and price, over the Removal and Duplication panels side by side (WorkshopLayout). Both
## panes are edged in the Steel Rim. Every price
## shows with the coin, red when the gold does not cover it.
##
## A click on a Mod selects it: its tag rises, its cog turns and its Buy shows at its foot, off
## while it cannot be afforded; a click on it again, or on nothing, lets it go, its cog stopping
## on the frame it reached. Buy puts the Mod in the Satchel:
## the gold counts down, a Sold space takes the tag's place, and nothing else moves. Removal's
## Choose a Card, off while its price cannot be paid, and Duplication's open the Collection
## Window for their use; once the visit's Duplication is used, its panel reads Sold. Satchel
## opens the Satchel over the Workshop, which buys every Item from it; Deckbox the Deckbox,
## which closes back here; and Leave the Stage Map. It takes the mouse only.
##
## --workshop opens the Workshop of a debug run (--run-seed=N, --stage=red, --tier=N as the
## Stage Map takes them), honoring --screenshot=/absolute/path.png.

const FLAG: String = "--workshop"
const TITLE: String = "Workshop"
const SATCHEL: String = "Satchel"
const DECKBOX: String = "Deckbox"
const LEAVE: String = "Leave"
const REMOVAL: String = "Removal"
const REMOVAL_WORDS: String = "Takes a Mod or Hex off of a card. Mods go back into your Satchel."
const DUPLICATION: String = "Duplication"
const DUPLICATION_WORDS: String = "Makes an exact copy of a card, with its Mods and Hexes."
const CHOOSE: String = "Choose a Card"

## Whether the screen reads the run from RunFlow when it is ready. Tests hand it one.
var starts_itself: bool = true
## How the screen opens another scene. Tests replace it.
var navigate: Callable = func(scene: String) -> void: SceneFade.change_scene(get_tree(), scene)
## Whether tags ease and the gold counts; a screen that is not paced shows everything at once.
var is_paced: bool = false
var game_speed: GameSpeed.Speed = GameSpeed.Speed.NORMAL
## The Pause Menu over the screen (milestone 21), made by begin().
var run_pause: RunPause = null
## Whether a Workshop has been left, so the --workshop flag opens it only once.
static var has_left: bool = false

var _run: Run = null
var _ground: Control = null
var _title: Label = null
var _count: Label = null
var _buttons: Array[Button] = []
var _mods: Array[StoreGood] = []
var _spots: Dictionary[StoreGood, StoreSpot] = {}
var _selected: StoreGood = null
var _removal_texts: Array[String] = []
var _removal_price: HBoxContainer = null
var _removal_button: Button = null
var _duplication_texts: Array[String] = []
var _duplication_button: Button = null
## What Duplication's panel reads at its foot once used: "Sold".
var _duplication_sold: Label = null
var _satchel: SatchelWindow = null
var _window: CollectionWindow = null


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
		walk_to_a_workshop(RunFlow.run)
		RunFlow.arrive()
	begin(RunFlow.run)
	if picture != "":
		for frame: int in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(picture)
		get_tree().quit()


## Moves the Hero of [param run], on its Start Node, to the Workshop beside it, as the
## --workshop flag asks.
static func walk_to_a_workshop(run: Run) -> void:
	for id: int in run.stage_visit.choices():
		if run.stage_visit.map.nodes[id].kind == StageMap.Kind.WORKSHOP:
			run.move_to(id)
			return


## Shows the Workshop [param run]'s Hero stands on, as it was left.
func begin(run: Run) -> void:
	_run = run
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground = StageIntro.ground_panel(run.stage_visit.stage)
	add_child(_ground)
	# A click on nothing lets the selected Mod go.
	var catcher: Control = Control.new()
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	StoreLook.take_clicks(catcher, func() -> void: _select(null))
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.mouse_default_cursor_shape = Control.CURSOR_ARROW
	add_child(catcher)
	_mods = WorkshopLayout.mods_in_order(run.workshop_stock())
	_add_bar()
	_add_board()
	_satchel = SatchelWindow.over(self, run, true)
	_satchel.use_pace(is_paced, game_speed)
	_satchel.sold.connect(_show_gold)
	run_pause = RunPause.over(self, func(scene: String) -> void: navigate.call(scene),
		GameSettings.PATH if starts_itself else "")


func title_text() -> String:
	return _title.text


## The gold panel's number, as it shows now.
func gold_text() -> String:
	return _count.text


## Satchel, Deckbox and Leave, in their order.
func top_buttons() -> Array[Button]:
	return _buttons.duplicate()


func button_named(words: String) -> Button:
	for each: Button in _buttons:
		if each.text == words:
			return each
	return null


## The Stage Intro's ground under everything.
func ground() -> Control:
	return _ground


## The Mods in their row, left to right, Sold ones included.
func mod_goods() -> Array[StoreGood]:
	return _mods.duplicate()


## What takes [param good]'s clicks: its tag's parchment.
func target_of(good: StoreGood) -> Control:
	return _spots[good].target


## Where [param good]'s tag stands now.
func place_of(good: StoreGood) -> Rect2:
	return _spots[good].target.get_global_rect()


## What [param good]'s tag says, top to bottom: its name, its type line and its words.
func texts_of(good: StoreGood) -> Array[String]:
	return _spots[good].texts.duplicate()


func price_text_of(good: StoreGood) -> String:
	return StoreLook.amount_of(_spots[good].price_row).text


func has_coin(good: StoreGood) -> bool:
	var coin: Control = _spots[good].price_row.get_child(0) as Control
	return coin is TextureRect and (coin as TextureRect).texture == load(StoreLook.COIN)


func is_price_red(good: StoreGood) -> bool:
	return StoreLook.is_red(_spots[good].price_row)


func selected() -> StoreGood:
	return _selected


## The Mod Icon heading [param good]'s tag.
func icon_of(good: StoreGood) -> ModIcon:
	return _spots[good].icon


func is_risen(good: StoreGood) -> bool:
	return StoreLook.is_lifted(_spots[good].lifter)


func buy_button_of(good: StoreGood) -> Button:
	return _spots[good].buy_button()


## Every Buy button showing now.
func showing_buys() -> Array[Button]:
	var showing: Array[Button] = []
	for good: StoreGood in _spots:
		# A Sold tag's Buy went with it.
		if good.is_sold:
			continue
		var buy: Button = _spots[good].buy_button()
		if Easing.is_shown(buy) and buy.visible:
			showing.append(buy)
	return showing


## The Sold space [param good] left, or null while it is for sale.
func sold_space_of(good: StoreGood) -> Control:
	return _spots[good].sold


## Removal's panel's name and words.
func removal_texts() -> Array[String]:
	return _removal_texts.duplicate()


func removal_price_text() -> String:
	return StoreLook.amount_of(_removal_price).text


func is_removal_price_red() -> bool:
	return StoreLook.is_red(_removal_price)


## Removal's Choose a Card.
func removal_button() -> Button:
	return _removal_button


## Duplication's panel's name and words.
func duplication_texts() -> Array[String]:
	return _duplication_texts.duplicate()


## Duplication's Choose a Card, or null once the visit's Duplication is used.
func duplication_button() -> Button:
	return _duplication_button


## "Sold" once the visit's Duplication is used, or "".
func duplication_status_text() -> String:
	return _duplication_sold.text if _duplication_sold != null else ""


## The Collection Window while it is open, or null.
func collection_window() -> CollectionWindow:
	return _window


func satchel() -> SatchelWindow:
	return _satchel


func _ease_seconds() -> float:
	return GameSpeed.seconds(Pacing.EASE_SECONDS, game_speed) if is_paced else 0.0


func _count_seconds() -> float:
	return GameSpeed.seconds(StoreLook.COUNT_SECONDS, game_speed) if is_paced else 0.0


## The Store's top bar: the title at its left, then the gold panel and the three buttons at its
## right.
func _add_bar() -> void:
	var bar: Panel = StoreLook.rimmed_pane(StoreLayout.BAR)
	# A click on the bar is not a click on the ground.
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bar)
	var holder: MarginContainer = StoreLook.inside(bar, 0)
	holder.add_theme_constant_override("margin_left", 24)
	# Leave stands as clear of the Steel Rim as the title does.
	holder.add_theme_constant_override("margin_right", 24)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(row)
	_title = StoreLook.text(TITLE, 36, StoreLook.TEXT, true)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_title)
	var gold: Control = StoreLook.gold_panel(_run.gold)
	_count = StoreLook.count_of(gold)
	row.add_child(gold)
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(12, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	_buttons = [StoreLook.button(SATCHEL, "satchel"), StoreLook.button(DECKBOX, "deckbox"), StoreLook.button(LEAVE)]
	_buttons[0].pressed.connect(func() -> void: _satchel.open())
	_buttons[1].pressed.connect(func() -> void:
		navigate.call(Screens.scene(RunFlow.open_deckbox(RunFlow.Screen.WORKSHOP))))
	_buttons[2].pressed.connect(_leave)
	for each: Button in _buttons:
		row.add_child(each)


## The board: the four Mods as tags in a row, and Removal and Duplication side by side under
## them, centered on one pane.
func _add_board() -> void:
	var pane: Panel = StoreLook.rimmed_pane(WorkshopLayout.BOARD)
	add_child(pane)
	var centered: CenterContainer = CenterContainer.new()
	centered.mouse_filter = Control.MOUSE_FILTER_IGNORE
	StoreLook.inside(pane, WorkshopLayout.BOARD_PAD).add_child(centered)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", WorkshopLayout.ROW_GAP)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centered.add_child(rows)
	var tags: HBoxContainer = HBoxContainer.new()
	tags.alignment = BoxContainer.ALIGNMENT_CENTER
	tags.add_theme_constant_override("separation", WorkshopLayout.TAG_GAP)
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(tags)
	for good: StoreGood in _mods:
		var spot: StoreSpot = StoreSpot.of_mod(good, _can_afford(good))
		_keep(spot)
		tags.add_child(spot.root)
	var services: HBoxContainer = HBoxContainer.new()
	services.alignment = BoxContainer.ALIGNMENT_CENTER
	services.add_theme_constant_override("separation", WorkshopLayout.TAG_GAP)
	services.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(services)
	services.add_child(_removal())
	services.add_child(_duplication())


func _keep(spot: StoreSpot) -> void:
	_spots[spot.good] = spot
	var good: StoreGood = spot.good
	spot.buy_button().pressed.connect(func() -> void: _buy(good))
	if good.is_sold:
		# Bought before the Workshop was left: its Sold space is there when it opens again, as
		# large as the tag, once the tag has been laid out.
		_show_bought.call_deferred(spot)
		return
	StoreLook.take_clicks(spot.target, func() -> void: _on_click(good))


func _show_bought(spot: StoreSpot) -> void:
	await get_tree().process_frame
	spot.sell_out(0.0)


## Removal's panel: its name, what it does, its price and Choose a Card, which is off while
## the price cannot be paid.
func _removal() -> Control:
	var can_pay: bool = _run.gold >= Prices.REMOVAL
	_removal_texts = [REMOVAL, REMOVAL_WORDS]
	_removal_price = StoreLook.price(Prices.REMOVAL, can_pay, true, 28)
	_removal_button = StoreLook.button(CHOOSE)
	_removal_button.disabled = not can_pay
	_removal_button.pressed.connect(_open_window.bind(CollectionWindow.Use.REMOVE))
	return _service(_removal_texts, _removal_price, _removal_button)


## Duplication's panel: its name, what it does and Choose a Card, or Sold once the visit's
## Duplication is used. Its price is the chosen card's, so the panel shows none.
func _duplication() -> Control:
	_duplication_texts = [DUPLICATION, DUPLICATION_WORDS]
	if _run.workshop_stock().is_duplication_used:
		_duplication_sold = _sold_words()
		return _service(_duplication_texts, null, _duplication_sold)
	_duplication_button = StoreLook.button(CHOOSE)
	_duplication_button.pressed.connect(_open_window.bind(CollectionWindow.Use.DUPLICATE))
	return _service(_duplication_texts, null, _duplication_button)


## A service's panel on parchment, as wide as two tags: [param texts], its name over what it
## does, and along its foot [param cost] (or nothing) at the left and [param last], its button
## or its Sold, at the right.
func _service(texts: Array[String], cost: Control, last: Control) -> Control:
	var panel: PanelContainer = StoreLook.paper(WorkshopLayout.SERVICE_PADDING)
	panel.custom_minimum_size = Vector2(WorkshopLayout.SERVICE_WIDTH, WorkshopLayout.SERVICE_HEIGHT)
	# A click on a service's panel is not a click on the ground.
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	column.add_child(StoreLook.text(texts[0], 30, StoreLook.INK, true))
	column.add_child(StoreLook.wrapped(texts[1], 22, StoreLook.INK, false, WorkshopLayout.SERVICE_WORDS_WIDTH))
	var room: Control = Control.new()
	room.custom_minimum_size = Vector2(0, 8)
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(room)
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(foot)
	if cost != null:
		foot.add_child(cost)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(spacer)
	last.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(last)
	return panel


func _sold_words() -> Label:
	var sold: Label = StoreLook.text(StoreLook.SOLD, 28, StoreLook.INK_MUTED, true)
	sold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return sold


func _can_afford(good: StoreGood) -> bool:
	return good.price() <= _run.gold


## A click on [param good] selects it, or lets it go if it is the one selected.
func _on_click(good: StoreGood) -> void:
	if good.is_sold:
		return
	_select(null if good == _selected else good)


## Selects [param good] in place of whatever was selected, or nothing for null.
func _select(good: StoreGood) -> void:
	if good == _selected:
		return
	if _selected != null:
		_spots[_selected].set_selected(false, false, _ease_seconds())
	_selected = good
	if good != null:
		_spots[good].set_selected(true, _can_afford(good), _ease_seconds())


## Buys [param good], if it can be afforded: the gold counts down, a Sold space takes its
## place, and what can no longer be afforded turns red.
func _buy(good: StoreGood) -> void:
	if _run.buy(good) != "":
		return
	_selected = null
	_spots[good].sell_out(_ease_seconds())
	_show_gold()


## The gold has changed: the panel counts to it, and each price is red or not as it covers it,
## Removal's included, whose Choose a Card is off while its price cannot be paid.
func _show_gold() -> void:
	StoreLook.count_gold(_count, _run.gold, _count_seconds())
	for good: StoreGood in _spots:
		if not good.is_sold:
			_spots[good].show_price(_can_afford(good))
	var can_pay: bool = _run.gold >= Prices.REMOVAL
	StoreLook.mark_price(_removal_price, can_pay, true)
	_removal_button.disabled = not can_pay


## A Choose a Card opens the Collection Window over the Workshop for [param use], under the
## Pause Menu.
func _open_window(use: CollectionWindow.Use) -> void:
	if _window != null:
		return
	_select(null)
	_window = CollectionWindow.over(self, _run, _ease_seconds(), _count_seconds(), use)
	move_child(_window, run_pause.get_index())
	_window.removed.connect(_show_gold)
	_window.duplicated.connect(_on_duplicated)
	_window.closed.connect(func() -> void: _window = null)


## The visit's one Duplication is used: the gold counts down, and its panel reads Sold where
## Choose a Card was.
func _on_duplicated() -> void:
	_show_gold()
	var foot: Control = _duplication_button.get_parent() as Control
	_duplication_button.queue_free()
	_duplication_button = null
	_duplication_sold = _sold_words()
	foot.add_child(_duplication_sold)
	Easing.fade_in(_duplication_sold, _ease_seconds())


func _leave() -> void:
	has_left = true
	navigate.call(Screens.scene(RunFlow.leave_shop()))
