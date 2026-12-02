extends GutTest
## WS1 to WS7 (milestone 25, signed off as prototypes/workshop_screen/): the Workshop's screen,
## driven by real mouse events through the input pipeline. A pane across the top holds
## "Workshop", the gold panel and Sell Cards, Satchel, Deckbox and Leave; under it the four
## Mods stand as tall tags in a row, cheapest first, over the Removal and Duplication panels
## side by side. A click selects a Mod, whose tag rises and shows its Buy; Buy buys it, leaving
## a Sold space, and the gold counts down. Each Choose a Card opens the Collection Window for
## its use, and Sell Cards opens it for a sale.

const MODS: String = "res://content/mods/%s.tres"
## A point of the board that nothing stands on.
const GROUND: Vector2 = Vector2(40, 130)

var _run: Run
var _viewport: SubViewport
var _screen: WorkshopScreen
var _went_to: Array[String] = []


func before_each() -> void:
	_went_to = []
	WorkshopScreen.has_left = false
	RunFlow.clear()
	_run = _at_a_workshop(4)


func after_each() -> void:
	if _viewport != null and is_instance_valid(_viewport):
		await _move_mouse(Vector2(1910, 1070))
	WorkshopScreen.has_left = false
	RunFlow.clear()
	await wait_process_frames(2)


## WS1: the top bar reads "Workshop", the gold held, and Sell Cards (changed after milestone
## 29), Satchel, Deckbox and Leave, on the Stage Intro's ground.
func test_the_top_bar_reads_workshop_the_gold_and_its_four_buttons() -> void:
	_run.gold = 137
	await _open_workshop()

	assert_eq(_screen.title_text(), "Workshop")
	assert_eq(_screen.gold_text(), "137")
	var words: Array[String] = []
	for each: Button in _screen.top_buttons():
		words.append(each.text)
	assert_eq(words, ["Sell Cards", "Satchel", "Deckbox", "Leave"] as Array[String])
	assert_not_null(_screen.ground())
	assert_eq(_screen.ground().get_global_rect(), Rect2(Vector2.ZERO, Vector2(1920, 1080)), "the whole screen")


## WS2: the four Mods stand as tags in a row, cheapest first and then by name.
func test_the_four_mods_stand_in_a_row_cheapest_first() -> void:
	await _open_workshop()

	var shown: Array[StoreGood] = _screen.mod_goods()
	assert_eq(shown.size(), 4)
	var expected: Array[StoreGood] = _run.workshop_stock().goods()
	expected.sort_custom(func(a: StoreGood, b: StoreGood) -> bool:
		return a.price() < b.price() if a.price() != b.price() else a.name().naturalnocasecmp_to(b.name()) < 0)
	assert_eq(_names(shown), _names(expected))
	for index: int in range(1, shown.size()):
		var left: Rect2 = _screen.place_of(shown[index - 1])
		var right: Rect2 = _screen.place_of(shown[index])
		assert_lt(left.position.x, right.position.x, "left to right")
		assert_almost_eq(left.position.y, right.position.y, 1.0, "in one row")
	assert_eq(_screen.place_of(shown[0]).size, Vector2(320, 512), "a tag is 320 by 512, its cog included")


## WS2: each tag has its name, its type line, its ModText words and its price with the coin.
func test_each_tag_reads_its_name_type_line_words_and_price() -> void:
	await _open_workshop()

	for good: StoreGood in _screen.mod_goods():
		var words: Array[String] = [good.mod.name, ModText.type_line_of(good.mod)]
		words.append(ModText.of(good.mod))
		assert_eq(_screen.texts_of(good), words, good.name())
		assert_eq(_screen.price_text_of(good), str(Prices.of_mod(good.mod)))
		assert_true(_screen.has_coin(good))


## WS2: a price is red when the gold does not cover it.
func test_a_price_is_red_when_the_gold_does_not_cover_it() -> void:
	var goods: Array[StoreGood] = _ordered()
	_run.gold = goods[0].price()
	await _open_workshop()

	for good: StoreGood in _screen.mod_goods():
		assert_eq(_screen.is_price_red(good), good.price() > _run.gold, good.name())


## WS3: a click selects a Mod: its tag rises and Buy shows at its foot.
func test_a_click_selects_a_mod_which_rises_and_shows_buy() -> void:
	_run.gold = 5000
	await _open_workshop()
	var good: StoreGood = _screen.mod_goods()[1]

	await _click(_center(_screen.target_of(good)))

	assert_eq(_screen.selected(), good)
	assert_true(_screen.is_risen(good))
	assert_eq(_screen.showing_buys(), [_screen.buy_button_of(good)] as Array[Button])
	assert_false(_screen.buy_button_of(good).disabled)
	var tag: Rect2 = _screen.place_of(good)
	assert_true(tag.encloses(_screen.buy_button_of(good).get_global_rect()), "Buy stands on the tag")
	assert_gt(_screen.buy_button_of(good).get_global_rect().position.y, tag.get_center().y, "at its foot")


## At the user's asking, after the port: the selected Mod's cog turns, and let go it stops on
## the frame it reached, picking up from that same frame when the Mod is selected again. No
## other cog turns.
func test_the_selected_mods_cog_turns_and_stops_where_it_was() -> void:
	await _open_workshop()
	var good: StoreGood = _screen.mod_goods()[0]
	var other: StoreGood = _screen.mod_goods()[1]
	var icon: ModIcon = _screen.icon_of(good)
	# Time is let go by in the test's own steps, not the frames'.
	icon.set_process(false)
	var one: float = 1.0 / ModIcon.FRAMES_PER_SECOND
	assert_false(icon.is_turning())

	await _click(_center(_screen.target_of(good)))
	assert_true(icon.is_turning())
	assert_false(_screen.icon_of(other).is_turning())
	icon.advance(one * 4)
	await _click(GROUND)

	assert_false(icon.is_turning())
	icon.advance(one * 9)
	assert_eq(icon.frame(), 4, "it stopped on the frame it reached")
	await _click(_center(_screen.target_of(good)))
	assert_true(icon.is_turning())
	assert_eq(icon.frame(), 4, "and picks up from it")
	icon.advance(one)
	assert_eq(icon.frame(), 5)
	await _click(_center(_screen.target_of(other)))
	assert_false(icon.is_turning(), "another Mod selected lets it go")
	assert_true(_screen.icon_of(other).is_turning())


## WS3: Buy is off while the Mod cannot be afforded.
func test_buy_is_off_while_the_mod_cannot_be_afforded() -> void:
	_run.gold = 0
	await _open_workshop()
	var good: StoreGood = _screen.mod_goods()[0]

	await _click(_center(_screen.target_of(good)))

	assert_eq(_screen.selected(), good)
	assert_true(_screen.buy_button_of(good).disabled)


## WS3: a click on the selected Mod or on nothing lets it go, and a click on another selects
## that one instead.
func test_a_click_on_it_again_or_on_nothing_lets_it_go() -> void:
	await _open_workshop()
	var first: StoreGood = _screen.mod_goods()[0]
	var second: StoreGood = _screen.mod_goods()[1]

	await _click(_center(_screen.target_of(first)))
	await _click(_center(_screen.target_of(first)))
	assert_null(_screen.selected(), "a click on it again")
	await _click(_center(_screen.target_of(first)))
	await _click(GROUND)
	assert_null(_screen.selected(), "a click on nothing")
	await _click(_center(_screen.target_of(first)))
	await _click(_center(_screen.target_of(second)))

	assert_eq(_screen.selected(), second)
	assert_false(_screen.is_risen(first))
	assert_true(_screen.is_risen(second))


## WS4: Buy puts the Mod in the Satchel, counts the gold down and leaves a Sold space where
## its tag stood, nothing else moving.
func test_buy_puts_the_mod_in_the_satchel_and_leaves_a_sold_space() -> void:
	_run.gold = 5000
	await _open_workshop()
	var good: StoreGood = _screen.mod_goods()[2]
	var held: int = _run.held_mods.count_of(good.mod)
	var places: Dictionary = _places()

	await _click(_center(_screen.target_of(good)))
	await _click(_center(_screen.buy_button_of(good)))

	assert_eq(_run.held_mods.count_of(good.mod), held + 1)
	assert_eq(_run.gold, 5000 - good.price())
	assert_eq(_screen.gold_text(), str(_run.gold))
	assert_not_null(_screen.sold_space_of(good))
	assert_null(_screen.selected())
	assert_true(_screen.showing_buys().is_empty())
	for other: StoreGood in _screen.mod_goods():
		if other != good:
			assert_eq(_screen.place_of(other), places[other], "%s has not moved" % other.name())


## WS4: after a purchase each price the gold no longer covers is red, Removal's included, and
## Removal's Choose a Card goes off with it.
func test_prices_the_gold_no_longer_covers_turn_red_removals_included() -> void:
	var goods: Array[StoreGood] = _ordered()
	_run.gold = goods[0].price() + 59
	await _open_workshop()
	assert_false(_screen.is_removal_price_red())

	await _click(_center(_screen.target_of(goods[0])))
	await _click(_center(_screen.buy_button_of(goods[0])))

	assert_eq(_run.gold, 59)
	for good: StoreGood in _screen.mod_goods():
		if not good.is_sold:
			assert_eq(_screen.is_price_red(good), good.price() > 59, good.name())
	assert_true(_screen.is_removal_price_red())
	assert_true(_screen.removal_button().disabled)


## WS5: Removal's panel reads its name, its words, 60 and Choose a Card, which is off while 60
## cannot be paid.
func test_the_removal_panel_reads_its_name_words_and_price() -> void:
	_run.gold = 60
	await _open_workshop()

	assert_eq(_screen.removal_texts(), ["Removal", "Takes a Mod or Hex off of a card. Mods go back into your Satchel."] as Array[String])
	assert_eq(_screen.removal_price_text(), "60")
	assert_eq(_screen.removal_button().text, "Choose a Card")
	assert_false(_screen.removal_button().disabled)
	_run.gold = 59
	await _open_workshop()
	assert_true(_screen.removal_button().disabled, "off while 60 cannot be paid")
	assert_true(_screen.is_removal_price_red())


## WS5: Duplication's panel reads its name, its words and Choose a Card.
func test_the_duplication_panel_reads_its_name_and_words() -> void:
	await _open_workshop()

	assert_eq(_screen.duplication_texts(), ["Duplication", "Makes an exact copy of a card, with its Mods and Hexes."] as Array[String])
	assert_eq(_screen.duplication_button().text, "Choose a Card")
	assert_false(_screen.duplication_button().disabled)


## WS6: Removal's Choose a Card opens the Collection Window for a Removal.
func test_removals_choose_a_card_opens_the_window_for_a_removal() -> void:
	_run.gold = 500
	await _open_workshop()

	await _click(_center(_screen.removal_button()))

	assert_not_null(_screen.collection_window())
	assert_eq(_screen.collection_window().use(), CollectionWindow.Use.REMOVE)
	assert_eq(_screen.collection_window().title_text(), "Remove Mods/Hexes")


## WS6: Duplication's Choose a Card opens it for a Duplication; after a Duplication the panel
## reads "Sold" and has no button for the rest of the visit.
func test_after_a_duplication_the_panel_reads_sold_for_the_rest_of_the_visit() -> void:
	_run.gold = 5000
	await _open_workshop()

	await _click(_center(_screen.duplication_button()))
	var window: CollectionWindow = _screen.collection_window()
	assert_not_null(window)
	assert_eq(window.use(), CollectionWindow.Use.DUPLICATE)
	var card: DeckbuilderCard = window.shown_cards().filter(func(shown: DeckbuilderCard) -> bool:
		return _run.can_duplicate(shown))[0]
	await _click(_center(window.cell_of(card)))
	await _click(_center(window.confirm_button()))
	await wait_process_frames(2)

	assert_null(_screen.collection_window(), "the window closed")
	assert_eq(_screen.gold_text(), str(_run.gold))
	assert_null(_screen.duplication_button())
	assert_eq(_screen.duplication_status_text(), "Sold")
	await _open_workshop()
	assert_null(_screen.duplication_button(), "Sold when the Workshop opens again")
	assert_eq(_screen.duplication_status_text(), "Sold")


## WS6: a Removal in the window counts the Workshop's gold down too.
func test_a_removal_counts_the_workshops_gold_down() -> void:
	_run.gold = 500
	# A Collection of two, so that both are in view.
	_run.collection = Collection.new()
	for file: String in ["grizzly_bears", "llanowar_elves"]:
		var run_card: MmRunCard = MmRunCard.new()
		run_card.base = load("res://content/cards/alpha/%s.tres" % file) as MmCardDefinition
		_run.collection.add(run_card)
	var card: DeckbuilderCard = _run.collection.cards()[0]
	card.attach(load(MODS % "vexing") as Mod)
	await _open_workshop()

	await _click(_center(_screen.removal_button()))
	var window: CollectionWindow = _screen.collection_window()
	# The window's grid is laid out a few frames after it opens.
	await wait_process_frames(6)
	await _click(_center(window.cell_of(card)))
	assert_eq(window.selected(), card)
	await _click(_center(window.mod_choices()[0]))
	await _click(_center(window.confirm_button()))

	assert_eq(_run.gold, 440)
	assert_eq(_screen.gold_text(), "440")


## The Satchel opens over the Workshop, with sell buttons.
func test_satchel_opens_the_satchel_over_the_workshop() -> void:
	await _open_workshop()

	await _click(_center(_screen.button_named("Satchel")))

	assert_true(_screen.satchel().is_open())
	assert_true(_screen.satchel().is_at_shop())


## WS7: Deckbox opens the Deckbox over the Workshop, and closing it returns there.
func test_deckbox_opens_the_deckbox_and_closing_it_returns_to_the_workshop() -> void:
	await _open_workshop()

	await _click(_center(_screen.button_named("Deckbox")))

	assert_eq(_went_to, [Screens.DECKBOX] as Array[String])
	assert_eq(RunFlow.close_deckbox(), RunFlow.Screen.WORKSHOP)


## WS7: Leave returns to the Stage Map, where a click on the Node reopens the Workshop as it
## was left.
func test_leave_returns_to_the_map_where_a_click_on_the_node_reopens_it() -> void:
	_run.gold = 5000
	await _open_workshop()
	var good: StoreGood = _screen.mod_goods()[0]
	await _click(_center(_screen.target_of(good)))
	await _click(_center(_screen.buy_button_of(good)))

	await _click(_center(_screen.button_named("Leave")))
	assert_eq(_went_to, [Screens.STAGE_MAP] as Array[String])
	_went_to.clear()
	var map: StageMapScreen = await _open_map()
	await _click(map.node_spot(_run.stage_visit.current))

	assert_eq(_went_to, [Screens.WORKSHOP] as Array[String])
	await _open_workshop()
	assert_not_null(_screen.sold_space_of(good), "the Workshop as it was left")


## WS7: --workshop opens the Workshop of a debug run.
func test_the_workshop_flag_opens_the_workshop_of_a_debug_run() -> void:
	RunFlow.clear()
	var menu: MainMenu = MainMenu.new()
	menu.navigate = func(scene: String) -> void: _went_to.append(scene)
	menu.quit = func() -> void: pass
	menu.arguments = PackedStringArray([WorkshopScreen.FLAG, "--run-seed=7"])
	add_child_autofree(menu)
	await wait_process_frames(2)

	assert_eq(_went_to, [Screens.WORKSHOP] as Array[String])
	assert_eq(RunFlow.run.run_seed, 7)
	assert_not_null(RunFlow.run.workshop_stock())


## A debug run standing on its first Workshop, with Run Seed [param run_seed], arrived at
## through RunFlow.
func _at_a_workshop(run_seed: int) -> Run:
	RunFlow.clear()
	var run: Run = Run.debug(run_seed)
	RunFlow.start(run)
	RunFlow.finish_intro()
	WorkshopScreen.walk_to_a_workshop(run)
	assert_eq(RunFlow.arrive(), RunFlow.Screen.WORKSHOP)
	return run


## The Workshop of the run in a viewport of its own, so that real events reach it.
func _open_workshop() -> void:
	if _viewport != null and is_instance_valid(_viewport):
		_viewport.queue_free()
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1920, 1080)
	_viewport.gui_disable_input = false
	add_child_autofree(_viewport)
	_screen = WorkshopScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	_viewport.add_child(_screen)
	_screen.size = Vector2(1920, 1080)
	_screen.begin(_run)
	await wait_process_frames(3)


func _open_map() -> StageMapScreen:
	_viewport.queue_free()
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(StageMapLayout.SCREEN)
	_viewport.gui_disable_input = false
	add_child_autofree(_viewport)
	var map: StageMapScreen = StageMapScreen.new()
	map.starts_itself = false
	map.navigate = func(scene: String) -> void: _went_to.append(scene)
	_viewport.add_child(map)
	map.size = StageMapLayout.SCREEN
	map.set_process(false)
	map.begin(_run)
	await wait_process_frames(3)
	return map


## The Workshop's Mods, cheapest first and then by name.
func _ordered() -> Array[StoreGood]:
	var goods: Array[StoreGood] = _run.workshop_stock().goods()
	goods.sort_custom(func(a: StoreGood, b: StoreGood) -> bool:
		return a.price() < b.price() if a.price() != b.price() else a.name().naturalnocasecmp_to(b.name()) < 0)
	return goods


func _names(goods: Array[StoreGood]) -> Array[String]:
	var names: Array[String] = []
	for good: StoreGood in goods:
		names.append(good.name())
	return names


## Where each Mod not Sold stands now.
func _places() -> Dictionary:
	var places: Dictionary = {}
	for good: StoreGood in _screen.mod_goods():
		if not good.is_sold:
			places[good] = _screen.place_of(good)
	return places


func _move_mouse(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	_viewport.push_input(motion)
	await wait_process_frames(2)


## A real press and release at [param at], then a frame for what it changed to be laid out.
func _click(at: Vector2) -> void:
	await _move_mouse(at)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		_viewport.push_input(click)
	await wait_process_frames(2)


func _center(control: Control) -> Vector2:
	assert_not_null(control)
	return control.get_global_rect().get_center()
