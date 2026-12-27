extends GutTest
## SL1 to SL4 (milestones 24 and 25, signed off as prototypes/satchel/ and the shops' step 3):
## selling from the Satchel at a shop, driven by real mouse events. Opened at a shop, each entry
## the shop buys has a sell button at its right, "Sell" with the coin and what the shop pays:
## either shop buys every Item (changed after milestone 29: a Store bought no Mod). The first
## click turns it into "Confirm", the cursor leaving turns it back, and the second click sells
## one of that Item. Opened from the Run Bar, no entry has one.

const Page := SatchelEntries.Page
const MODS: String = "res://content/mods/%s.tres"
const BIG_GULP: String = "res://content/potions/big_gulp.card"
const SEERS_CUIRASS: String = "res://content/armor/seers_cuirass.tres"

var _run: Run
var _viewport: SubViewport
var _store: StoreScreen
var _workshop: WorkshopScreen
var _map: StageMapScreen
var _went_to: Array[String] = []


func before_each() -> void:
	_went_to = []
	RunFlow.clear()
	_run = Run.debug(4)
	RunFlow.start(_run)
	RunFlow.finish_intro()


func after_each() -> void:
	if _viewport != null and is_instance_valid(_viewport):
		await _move_mouse(Vector2(1910, 1070))
	RunFlow.clear()
	await wait_process_frames(2)


## SL1, changed after milestone 29: opened at a Store, every entry on all three pages has
## "Sell" with the coin and a third of its price, a Mod's too, but a Unique Mod's, which has no
## price (ADR 0070).
func test_at_a_store_every_entry_has_a_sell_button() -> void:
	await _open_at_store()

	for page: Page in [Page.ARMOR, Page.MODS, Page.POTIONS]:
		_satchel().show_page(page)
		await wait_process_frames(2)
		assert_false(_satchel().entries().is_empty())
		for entry: SatchelEntry in _satchel().entries():
			_assert_sells_as_it_should(entry)


## SL1: at a Workshop every entry on all three pages has one.
func test_at_a_workshop_every_entry_has_a_sell_button() -> void:
	await _open_at_workshop()

	for page: Page in [Page.ARMOR, Page.MODS, Page.POTIONS]:
		_satchel().show_page(page)
		await wait_process_frames(2)
		assert_false(_satchel().entries().is_empty())
		for entry: SatchelEntry in _satchel().entries():
			_assert_sells_as_it_should(entry)


## SL1: opened from the Run Bar, no entry has one, even standing on a shop's Node.
func test_opened_from_the_run_bar_no_entry_has_one() -> void:
	WorkshopScreen.walk_to_a_workshop(_run)
	RunFlow.arrive()
	RunFlow.leave_shop()
	await _open_map()
	await _click(_center(_map.run_bar().button(RunBar.SATCHEL)))
	assert_true(_satchel().is_open())

	for page: Page in [Page.ARMOR, Page.MODS, Page.POTIONS]:
		_satchel().show_page(page)
		await wait_process_frames(2)
		for entry: SatchelEntry in _satchel().entries():
			assert_null(_satchel().sell_button_of(entry.name), entry.name)


## SL2: the first click turns it into "Confirm" and sells nothing; the cursor leaving turns it
## back.
func test_the_first_click_turns_it_into_confirm_and_leaving_turns_it_back() -> void:
	await _open_at_workshop()
	_satchel().show_page(Page.POTIONS)
	await wait_process_frames(2)
	var gold: int = _run.gold
	var held: Array = _held()
	var button: Button = _satchel().sell_button_of("Big Gulp")

	await _click(_center(button))

	assert_eq(StoreLook.button_words(button), "Confirm")
	assert_eq(StoreLook.button_price(button), "")
	assert_eq(_run.gold, gold)
	assert_eq(_held(), held)
	await _move_mouse(_center(_satchel().close_button()))
	assert_eq(StoreLook.button_words(button), "Sell")
	assert_eq(StoreLook.button_price(button), str(Prices.sale_of_item(load(BIG_GULP))))


## SL3: the second click sells one: the count drops, and the shop's gold counts up.
func test_the_second_click_sells_one_and_the_gold_counts_up() -> void:
	await _open_at_workshop()
	_satchel().show_page(Page.POTIONS)
	await wait_process_frames(2)
	var big_gulp: MmCardDefinition = load(BIG_GULP) as MmCardDefinition
	assert_eq(_run.held_potions.count_of(big_gulp), 2)
	assert_eq(_satchel().texts_of("Big Gulp")[0], "Big Gulp ×2")
	var button: Button = _satchel().sell_button_of("Big Gulp")

	await _click(_center(button))
	await _click(_center(button))

	assert_eq(_run.held_potions.count_of(big_gulp), 1)
	assert_eq(_run.gold, Prices.sale_of_item(big_gulp))
	assert_eq(_satchel().texts_of("Big Gulp")[0], "Big Gulp")
	assert_eq(_workshop.gold_text(), str(_run.gold), "the Workshop's gold counts up")
	assert_eq(StoreLook.button_words(button), "Sell", "ready to sell another")


## SL3: selling the last of an Item takes its entry away.
func test_selling_the_last_takes_the_entry_away() -> void:
	await _open_at_workshop()
	_satchel().show_page(Page.MODS)
	await wait_process_frames(2)
	var strong: Mod = load(MODS % "strong") as Mod
	assert_eq(_run.held_mods.count_of(strong), 1)
	var button: Button = await _sell_button_in_view("Strong")

	await _click(_center(button))
	await _click(_center(button))
	await wait_process_frames(2)

	assert_eq(_run.held_mods.count_of(strong), 0)
	assert_null(_satchel().entry_of("Strong"))
	assert_null(_satchel().sell_button_of("Strong"))


## SL3: at a Store, the Store's gold counts up.
func test_at_a_store_the_stores_gold_counts_up() -> void:
	await _open_at_store()
	_satchel().show_page(Page.POTIONS)
	await wait_process_frames(2)
	var button: Button = _satchel().sell_button_of("Big Gulp")

	await _click(_center(button))
	await _click(_center(button))

	assert_eq(_store.gold_text(), str(Prices.sale_of_item(load(BIG_GULP))))


## SL4: selling the last of a Worn Armor empties its Armor Slot.
func test_selling_the_last_of_a_worn_armor_empties_its_slot() -> void:
	var cuirass: Armor = load(SEERS_CUIRASS) as Armor
	_run.held_armor.put_on(cuirass)
	await _open_at_workshop()
	assert_eq(_satchel().slot_armor(cuirass.slot), cuirass)
	var button: Button = await _sell_button_in_view(cuirass.name)

	await _click(_center(button))
	await _click(_center(button))
	await wait_process_frames(2)

	assert_false(_run.held_armor.is_worn(cuirass))
	assert_null(_satchel().slot_armor(cuirass.slot))
	assert_null(_satchel().entry_of(cuirass.name))


## SL4: a click on a sell button never puts an Armor on.
func test_a_click_on_a_sell_button_never_puts_an_armor_on() -> void:
	var cuirass: Armor = load(SEERS_CUIRASS) as Armor
	_run.held_armor.add(cuirass)
	await _open_at_workshop()
	var button: Button = await _sell_button_in_view(cuirass.name)

	await _click(_center(button))
	assert_false(_run.held_armor.is_worn(cuirass), "Confirm puts nothing on")
	await _click(_center(button))

	assert_false(_run.held_armor.is_worn(cuirass), "a sale puts nothing on")
	assert_eq(_run.held_armor.count_of(cuirass), 1)


## SL4: a click on a sell button never takes an Armor off while one is still held.
func test_a_click_on_a_sell_button_never_takes_an_armor_off() -> void:
	var cuirass: Armor = load(SEERS_CUIRASS) as Armor
	_run.held_armor.add(cuirass)
	_run.held_armor.put_on(cuirass)
	await _open_at_workshop()
	var button: Button = await _sell_button_in_view(cuirass.name)

	await _click(_center(button))
	assert_true(_run.held_armor.is_worn(cuirass), "Confirm takes nothing off")
	await _click(_center(button))

	assert_true(_run.held_armor.is_worn(cuirass), "one is still held, and still Worn")
	assert_eq(_satchel().slot_armor(cuirass.slot), cuirass)


## Asserts that [param entry] sells for a third of its price, or, a Unique Mod's, not at all.
func _assert_sells_as_it_should(entry: SatchelEntry) -> void:
	if entry.mod != null and entry.mod.rarity == Mod.Rarity.UNIQUE:
		assert_null(_satchel().sell_button_of(entry.name), entry.name)
		return
	_assert_sells_for(entry, Prices.sale_of_item(_item_of(entry)))


## Asserts that [param entry] has a sell button reading "Sell" with the coin and [param price].
func _assert_sells_for(entry: SatchelEntry, price: int) -> void:
	var button: Button = _satchel().sell_button_of(entry.name)
	assert_not_null(button, entry.name)
	if button == null:
		return
	assert_eq(StoreLook.button_words(button), "Sell", entry.name)
	assert_eq(StoreLook.button_price(button), str(price), entry.name)
	assert_true((button.get_node("Row/Coin") as Control).visible, "%s has the coin" % entry.name)
	assert_false(button.disabled)


## The sell button of the entry named [param entry_name], scrolled into view.
func _sell_button_in_view(entry_name: String) -> Button:
	assert_not_null(_satchel().entry_node(entry_name), entry_name)
	_satchel().scroll().ensure_control_visible(_satchel().entry_node(entry_name))
	await wait_process_frames(3)
	return _satchel().sell_button_of(entry_name)


## The Item [param entry] lists.
func _item_of(entry: SatchelEntry) -> Resource:
	if entry.armor != null:
		return entry.armor
	if entry.mod != null:
		return entry.mod
	return entry.potion


## What the run holds and wears, to compare.
func _held() -> Array:
	return [_run.held_armor.worn(), _run.held_armor.kinds(), _run.held_mods.kinds(), _run.held_potions.all()]


func _satchel() -> SatchelWindow:
	if _workshop != null and is_instance_valid(_workshop):
		return _workshop.satchel()
	if _store != null and is_instance_valid(_store):
		return _store.satchel()
	return _map.satchel()


## The run's first Store in a viewport of its own, with the Satchel opened from its button.
func _open_at_store() -> void:
	for id: int in _run.stage_visit.choices():
		if _run.stage_visit.map.nodes[id].kind == StageMap.Kind.STORE:
			_run.move_to(id)
	RunFlow.arrive()
	_make_viewport()
	_store = StoreScreen.new()
	_store.starts_itself = false
	_store.navigate = func(scene: String) -> void: _went_to.append(scene)
	_viewport.add_child(_store)
	_store.size = Vector2(1920, 1080)
	_store.begin(_run)
	await wait_process_frames(3)
	await _click(_center(_store.button_named("Satchel")))
	assert_true(_satchel().is_open())


## The run's first Workshop in a viewport of its own, with the Satchel opened from its button.
func _open_at_workshop() -> void:
	WorkshopScreen.walk_to_a_workshop(_run)
	RunFlow.arrive()
	_make_viewport()
	_workshop = WorkshopScreen.new()
	_workshop.starts_itself = false
	_workshop.navigate = func(scene: String) -> void: _went_to.append(scene)
	_viewport.add_child(_workshop)
	_workshop.size = Vector2(1920, 1080)
	_workshop.begin(_run)
	await wait_process_frames(3)
	await _click(_center(_workshop.button_named("Satchel")))
	assert_true(_satchel().is_open())


func _open_map() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(StageMapLayout.SCREEN)
	_viewport.gui_disable_input = false
	add_child_autofree(_viewport)
	_map = StageMapScreen.new()
	_map.starts_itself = false
	_map.navigate = func(scene: String) -> void: _went_to.append(scene)
	_viewport.add_child(_map)
	_map.size = StageMapLayout.SCREEN
	_map.set_process(false)
	_map.begin(_run)
	await wait_process_frames(3)


func _make_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1920, 1080)
	_viewport.gui_disable_input = false
	add_child_autofree(_viewport)


func _move_mouse(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	_viewport.push_input(motion)
	await wait_process_frames(2)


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
