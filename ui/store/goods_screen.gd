class_name GoodsScreen
extends Control
## What the Store's screen and the Workshop's share: a full screen on the Stage Intro's ground,
## with a bar across the top holding its title, the gold panel and its buttons; goods that each
## stand in a StoreSpot with a price, one of them selected at a time by a click; the Satchel
## over the screen, and the Pause Menu over that. Each screen lays out its own goods and says
## what buying one does.

const SELL_CARDS: String = "Sell Cards"
const SATCHEL: String = "Satchel"
const DECKBOX: String = "Deckbox"
const LEAVE: String = "Leave"

## Whether the screen reads the run from RunFlow when it is ready. Tests hand it one.
var starts_itself: bool = true
## How the screen opens another scene. Tests replace it.
var navigate: Callable = func(scene: String) -> void: SceneFade.change_scene(get_tree(), scene)
## Whether goods ease and the gold counts; a screen that is not paced shows everything at once.
var is_paced: bool = false
var game_speed: GameSpeed.Speed = GameSpeed.Speed.NORMAL
## The Pause Menu over the screen (milestone 21), made by begin().
var run_pause: RunPause = null

var _run: Run = null
var _ground: Control = null
var _title: Label = null
var _count: Label = null
var _buttons: Array[Button] = []
var _spots: Dictionary[StoreGood, StoreSpot] = {}
var _selected: StoreGood = null
var _satchel: SatchelWindow = null
var _window: CollectionWindow = null


func title_text() -> String:
	return _title.text


## The gold panel's number, as it shows now.
func gold_text() -> String:
	return _count.text


## The bar's buttons, in their order.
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


## What takes [param good]'s clicks.
func target_of(good: StoreGood) -> Control:
	return _spots[good].target


func price_text_of(good: StoreGood) -> String:
	return StoreLook.amount_of(_spots[good].price_row).text


func has_coin(good: StoreGood) -> bool:
	var coin: Control = _spots[good].price_row.get_child(0) as Control
	return coin is TextureRect and (coin as TextureRect).texture == load(StoreLook.COIN)


func is_price_red(good: StoreGood) -> bool:
	return StoreLook.is_red(_spots[good].price_row)


func selected() -> StoreGood:
	return _selected


func is_risen(good: StoreGood) -> bool:
	return StoreLook.is_lifted(_spots[good].lifter)


func buy_button_of(good: StoreGood) -> Button:
	return _spots[good].buy_button()


## The Sold space [param good] left, or null while it is for sale.
func sold_space_of(good: StoreGood) -> Control:
	return _spots[good].sold


## The Collection Window while it is open, or null.
func collection_window() -> CollectionWindow:
	return _window


func satchel() -> SatchelWindow:
	return _satchel


func _ease_seconds() -> float:
	return GameSpeed.seconds(Pacing.EASE_SECONDS, game_speed) if is_paced else 0.0


func _count_seconds() -> float:
	return GameSpeed.seconds(StoreLook.COUNT_SECONDS, game_speed) if is_paced else 0.0


## The start of begin(): [param run]'s Stage Intro's ground under everything, and over it
## what takes a click on nothing, which lets the selected good go.
func _add_ground(run: Run) -> void:
	_run = run
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground = StageIntro.ground_panel(run.stage_visit.stage)
	add_child(_ground)
	var catcher: Control = Control.new()
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	StoreLook.take_clicks(catcher, func() -> void: _select(null))
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.mouse_default_cursor_shape = Control.CURSOR_ARROW
	add_child(catcher)


## The end of begin(): the Satchel over the screen, which buys from it, and the Pause Menu
## over that.
func _add_satchel_and_pause(run: Run) -> void:
	_satchel = SatchelWindow.over(self, run, true)
	_satchel.use_pace(is_paced, game_speed)
	_satchel.sold.connect(_show_gold)
	run_pause = RunPause.over(self, func(scene: String) -> void: navigate.call(scene),
		GameSettings.PATH if starts_itself else "")
	run_pause.escape_first = _close_first


## What Escape does before the Pause Menu opens (milestone 28): closes the Satchel or the
## Collection Window, and says whether it did.
func _close_first() -> bool:
	if _satchel.is_open():
		_satchel.close()
	elif _window != null:
		_window.close()
	else:
		return false
	return true


## The top bar on [param bar]: [param title] at its left, then the gold panel, with
## [param margin_right] of room at its right. Returns the row its buttons then go in.
func _add_bar_on(bar: Panel, title: String, margin_right: int) -> HBoxContainer:
	# A click on the bar is not a click on the ground.
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bar)
	var holder: MarginContainer = StoreLook.inside(bar, 0)
	holder.add_theme_constant_override("margin_left", 24)
	holder.add_theme_constant_override("margin_right", margin_right)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(row)
	_title = StoreLook.text(title, 36, StoreLook.TEXT, true)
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
	return row


func _keep(spot: StoreSpot) -> void:
	_spots[spot.good] = spot
	var good: StoreGood = spot.good
	spot.buy_button().pressed.connect(func() -> void: _buy(good))
	if good.is_sold:
		# Bought before the screen was left: its Sold space is there when it opens again, as
		# large as the good, once the good has been laid out.
		_show_bought.call_deferred(spot)
		return
	StoreLook.take_clicks(spot.target, func() -> void: _on_click(good))


func _show_bought(spot: StoreSpot) -> void:
	await get_tree().process_frame
	spot.sell_out(0.0)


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


## Buys [param good], if it can be afforded: each screen's own.
func _buy(_good: StoreGood) -> void:
	pass


## The gold has changed: the panel counts to it, and each price is red or not as it covers it.
func _show_gold() -> void:
	StoreLook.count_gold(_count, _run.gold, _count_seconds())
	for good: StoreGood in _spots:
		if not good.is_sold:
			_spots[good].show_price(_can_afford(good))
