extends GutTest
## S1 to S12 (milestone 26, signed off as prototypes/trove_screen/, layout B): the Trove's
## window over the Stage Map, driven by real mouse events. It opens when the glide onto a
## Trove's Node ends, in the Spoils' window style with "Trove" on its bar, the Worn column down
## its left and the three Items stacked beside it as the Satchel's entries are, each with its
## own Take button. A first click turns it to Confirm, the cursor leaving turns it back, and a
## second click takes the Item: its entry is ringed, the other two fade, and after a moment
## the window closes to the Stage Map. Nothing else closes it. The Run Bar stays lit above the
## dimming.

const Walk := preload("res://tests/support/trove_walk.gd")

var _run: Run
var _viewport: SubViewport
var _map: StageMapScreen
var _went_to: Array[String] = []


func before_each() -> void:
	_went_to = []
	RunFlow.clear()


func after_each() -> void:
	if _viewport != null and is_instance_valid(_viewport):
		await _move_mouse(Vector2(1910, 1070))
	RunFlow.clear()
	await wait_process_frames(2)


## S1: arriving at a Trove's Node opens the window when the glide ends.
func test_arriving_at_a_trove_opens_the_window_when_the_glide_ends() -> void:
	await _open_on_the_elite()
	assert_false(_trove().is_open())

	await _click(_map.node_spot(Walk.trove_ahead(_run)))
	assert_true(_map.is_gliding())
	assert_false(_trove().is_open(), "not before the glide ends")
	_map.advance(10.0)
	await wait_process_frames(2)

	assert_eq(_run.stage_visit.node().kind, StageMap.Kind.TROVE)
	assert_true(_trove().is_open())
	assert_eq(_trove().entries().size(), 3)
	assert_true(_went_to.is_empty(), "it opens over the Stage Map, which stays")


## S1: under the window the Stage Map takes no clicks and names no Node.
func test_under_the_window_the_map_takes_no_clicks_and_names_no_node() -> void:
	await _open_at_the_trove()
	var elite: int = _run.stage_visit.map.parents_of(_run.stage_visit.current)[0].id

	_map.point_at(_map.node_spot(elite))
	assert_eq(_map.label_text(), "")
	_map.point_at(_map.node_spot(_run.stage_visit.current))
	assert_eq(_map.label_text(), "")
	assert_true(_map.glowing().is_empty())
	assert_false(_map.click_at(_map.node_spot(_run.stage_visit.node().forward[0])))
	await _click(_map.node_spot(_run.stage_visit.node().forward[0]))
	assert_false(_map.is_gliding())
	assert_eq(_run.stage_visit.node().kind, StageMap.Kind.TROVE)


## S2: there are three entries, each with its name, its type line and its words as the Satchel
## writes them.
func test_each_entry_reads_as_the_satchel_writes_it() -> void:
	await _open_at_the_trove(true)
	var items: Array[Resource] = _run.trove_offer().items()

	assert_eq(_trove().entries().size(), 3)
	for index: int in 3:
		var entry: SatchelEntry = SatchelEntries.entry_of(items[index])
		var expected: Array[String] = [entry.title(), entry.type_line]
		expected.append_array(entry.lines)
		assert_eq(_trove().texts_of(index), expected, "entry %d" % index)
	assert_eq(_trove().texts_of(0)[0], "Seer's Cuirass")
	assert_eq(_trove().texts_of(0)[1], "Cuirass")


## S2: a Mod's picture is the Mod Icon in its Rarity's color, a Potion Icon's plate is its
## Rarity's color, and an Armor Icon and a Mod Icon have no plate.
func test_each_kind_of_picture_is_drawn_on_its_own_ground() -> void:
	await _open_at_the_trove(true)
	var items: Array[Resource] = _run.trove_offer().items()

	var armor: TextureRect = _trove().picture_of(0) as TextureRect
	assert_not_null(armor)
	assert_false(armor is ModIcon)
	assert_eq(armor.texture, (items[0] as Armor).icon)
	assert_false(_trove().has_plate(0))
	var cog: ModIcon = _trove().picture_of(1) as ModIcon
	assert_not_null(cog, "A Mod's picture is its Mod Icon.")
	assert_eq(cog.rarity(), (items[1] as Mod).rarity)
	assert_false(_trove().has_plate(1))
	var potion: PotionArt = _trove().picture_of(2) as PotionArt
	assert_not_null(potion, "A Potion's picture is its Potion Icon.")
	assert_eq(potion.key(), "big_gulp")
	assert_eq(potion.plate_color(), PotionArt.PLATES[(items[2] as MmCardDefinition).rarity])
	assert_true(_trove().has_plate(2))


## S3: the Worn column shows the Hero's Portrait, their name and the three Armor Slots, each
## with what is Worn there or the outline of its kind.
func test_the_worn_column_shows_the_hero_and_their_armor_slots() -> void:
	_run = _a_run_on_the_trove(true)
	var helm: Armor = load(Walk.LIONSGUARD_HELM) as Armor
	_run.held_armor.put_on(helm)
	await _open_map()

	assert_eq(_trove().hero_name(), _run.hero_name())
	assert_eq(_trove().hero_portrait(), _run.hero.portrait)
	assert_eq(_trove().slot_armor(Armor.Slot.HELM), helm)
	assert_eq(_trove().slot_picture(Armor.Slot.HELM).texture, helm.icon)
	for slot: Armor.Slot in [Armor.Slot.CUIRASS, Armor.Slot.GREAVES]:
		assert_null(_trove().slot_armor(slot))
		assert_eq(_trove().slot_picture(slot).texture, SatchelLook.slot_outline(slot))


## S4: the window's own words are "Trove" and "Take" on each entry, and nothing else.
func test_the_windows_own_words_are_trove_and_take() -> void:
	await _open_at_the_trove(true)
	var theirs: Array[String] = [_trove().hero_name()]
	for index: int in 3:
		theirs.append_array(_trove().texts_of(index))

	var own: Array[String] = []
	for found: Node in _trove().window().find_children("*", "Label", true, false):
		if not theirs.has((found as Label).text):
			own.append((found as Label).text)
	for found: Node in _trove().window().find_children("*", "Button", true, false):
		own.append((found as Button).text)
	own.sort()

	assert_eq(own, ["Take", "Take", "Take", "Trove"] as Array[String])


## S5: a first click on Take turns it to "Confirm", the cursor leaving turns it back, and
## nothing is taken.
func test_a_first_click_turns_take_to_confirm_and_leaving_turns_it_back() -> void:
	await _open_at_the_trove(true)
	var held: Array = _held()
	var take: Button = _trove().take_button(1)
	assert_eq(take.text, "Take")

	await _click(_center(take))
	assert_eq(take.text, "Confirm")
	assert_eq(_trove().taken(), -1)
	assert_eq(_held(), held)

	await _move_mouse(Vector2(100, 600))
	assert_eq(take.text, "Take")
	assert_eq(_held(), held)
	assert_not_null(_run.trove_offer())


## S6: a second click takes the Item: its entry is ringed, the other two fade, and no button
## takes a click.
func test_a_second_click_takes_the_item() -> void:
	await _open_at_the_trove(true)
	var mod: Mod = _run.trove_offer().items()[1] as Mod
	var held: int = _run.held_mods.count_of(mod)
	var take: Button = _trove().take_button(1)

	await _click(_center(take))
	await _click(_center(take))

	assert_eq(_trove().taken(), 1)
	assert_eq(_run.held_mods.count_of(mod), held + 1)
	assert_null(_run.trove_offer())
	assert_true(_trove().is_ringed(1))
	for index: int in [0, 2]:
		assert_false(_trove().is_ringed(index))
		assert_almost_eq(_trove().entry_node(index).modulate.a, 0.25, 0.001, "entry %d fades" % index)
	assert_almost_eq(_trove().entry_node(1).modulate.a, 1.0, 0.001)
	for index: int in 3:
		assert_true(_trove().take_button(index).disabled, "button %d" % index)
	var after: Array = _held()
	await _click(_center(_trove().take_button(0)))
	await _click(_center(_trove().take_button(0)))
	assert_eq(_held(), after, "no button takes a click")


## S6: after the moment the window closes, and the Stage Map takes clicks again.
func test_after_the_moment_the_window_closes_to_the_map() -> void:
	await _open_at_the_trove(true)
	var take: Button = _trove().take_button(2)
	await _click(_center(take))
	await _click(_center(take))
	assert_true(_trove().is_open(), "for the moment after the take")

	_trove().advance(1.0)
	await wait_process_frames(2)

	assert_false(_trove().is_open())
	assert_null(_trove().window())
	var onward: int = _run.stage_visit.choices()[0]
	assert_eq(_map.glowing(), _run.stage_visit.choices())
	await _click(_map.node_spot(onward))
	assert_true(_map.is_gliding())


## S7: a taken Armor that is put on shows in its Armor Slot, ringed.
func test_a_taken_armor_put_on_shows_in_its_slot_ringed() -> void:
	await _open_at_the_trove(true)
	var cuirass: Armor = _run.trove_offer().items()[0] as Armor
	assert_null(_trove().slot_armor(Armor.Slot.CUIRASS))

	await _click(_center(_trove().take_button(0)))
	await _click(_center(_trove().take_button(0)))

	assert_eq(_trove().slot_armor(Armor.Slot.CUIRASS), cuirass)
	assert_eq(_trove().slot_picture(Armor.Slot.CUIRASS).texture, cuirass.icon)
	assert_true(_trove().is_slot_ringed(Armor.Slot.CUIRASS))
	assert_false(_trove().is_slot_ringed(Armor.Slot.HELM))


## S7: a taken Armor only held leaves the column as it was.
func test_a_taken_armor_only_held_leaves_the_column_as_it_was() -> void:
	_run = _a_run_on_the_trove(true)
	var cuirass: Armor = _run.trove_offer().items()[0] as Armor
	var worn: Armor = null
	for armor: Armor in _run.held_armor.kinds():
		if armor.slot == Armor.Slot.CUIRASS and armor != cuirass:
			worn = armor
	_run.held_armor.put_on(worn)
	await _open_map()

	await _click(_center(_trove().take_button(0)))
	await _click(_center(_trove().take_button(0)))

	assert_eq(_trove().slot_armor(Armor.Slot.CUIRASS), worn)
	assert_eq(_trove().slot_picture(Armor.Slot.CUIRASS).texture, worn.icon)
	for slot: Armor.Slot in Armor.Slot.values():
		assert_false(_trove().is_slot_ringed(slot))


## S8: nothing but a take closes the window: not a click on the dimmed ground, nor one on the
## window, nor a key.
func test_nothing_but_a_take_closes_the_window() -> void:
	await _open_at_the_trove(true)

	await _click(Vector2(100, 600))
	assert_true(_trove().is_open(), "a click on the dimmed ground")
	await _click(_trove().window().get_global_rect().position + Vector2(40, 40))
	assert_true(_trove().is_open(), "a click on the window")
	for keycode: Key in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = keycode
		key.pressed = true
		_viewport.push_input(key)
		key = key.duplicate() as InputEventKey
		key.pressed = false
		_viewport.push_input(key)
		await wait_process_frames(2)
		if _map.run_pause.is_open():
			_map.run_pause.close()
			await wait_process_frames(2)
		assert_true(_trove().is_open(), "key %s" % keycode)
	assert_not_null(_run.trove_offer())


## S9: the Run Bar is not dimmed: Satchel opens the Satchel over the Trove.
func test_satchel_opens_the_satchel_over_the_trove() -> void:
	await _open_at_the_trove(true)

	await _click(_center(_map.run_bar().button(RunBar.SATCHEL)))

	assert_true(_map.satchel().is_open())
	assert_true(_trove().is_open())
	assert_gt(_map.satchel().get_index(), _trove().get_index(), "the Satchel lies over the Trove")
	await _click(_center(_map.satchel().close_button()))
	await wait_process_frames(2)
	assert_false(_map.satchel().is_open())
	assert_true(_trove().is_open())


## S9: Armor put on in the Satchel over the Trove shows in the Trove's Worn column once it
## closes.
func test_armor_put_on_in_the_satchel_shows_in_the_troves_column() -> void:
	await _open_at_the_trove(true)
	var helm: Armor = load(Walk.LIONSGUARD_HELM) as Armor

	await _click(_center(_map.run_bar().button(RunBar.SATCHEL)))
	_run.held_armor.put_on(helm)
	await _click(_center(_map.satchel().close_button()))
	await wait_process_frames(2)

	assert_eq(_trove().slot_armor(Armor.Slot.HELM), helm)


## S9: Deckbox opens the Deckbox, whose Close returns to the Trove with the same Items.
func test_deckbox_opens_the_deckbox_whose_close_returns_to_the_trove() -> void:
	await _open_at_the_trove()
	var items: Array[Resource] = _run.trove_offer().items()

	await _click(_center(_map.run_bar().button(RunBar.DECKBOX)))
	assert_eq(_went_to, [Screens.DECKBOX] as Array[String])

	assert_eq(RunFlow.close_deckbox(), RunFlow.Screen.STAGE_MAP)
	await _open_map()
	assert_true(_trove().is_open())
	assert_eq(_trove().items(), items)
	assert_almost_eq(_trove().layer().modulate.a, 1.0, 0.001, "at once, under the Scene Fade")


## S10: paced, the window fades in and out over 0.25 seconds at Blazing, at the Game Speed.
func test_paced_it_fades_over_a_quarter_second_at_blazing() -> void:
	await _open_on_the_elite()
	_trove().use_pace(true, GameSpeed.Speed.BLAZING)
	assert_almost_eq(_trove().fade_seconds, 0.25, 0.0001)
	assert_almost_eq(_trove().hold_seconds, 0.6, 0.0001)
	_trove().use_pace(true, GameSpeed.Speed.NORMAL)
	assert_almost_eq(_trove().fade_seconds, 0.5, 0.0001)
	assert_almost_eq(_trove().hold_seconds, 1.2, 0.0001)
	_trove().use_pace(true, GameSpeed.Speed.BLAZING)

	await _click(_map.node_spot(Walk.trove_ahead(_run)))
	_map.advance(10.0)
	assert_true(_trove().is_open())
	assert_lt(_trove().layer().modulate.a, 0.5, "fading in")
	await wait_seconds(0.4)
	assert_almost_eq(_trove().layer().modulate.a, 1.0, 0.001)

	_trove().set_process(true)
	var take: Button = _trove().take_button(0)
	await _click(_center(take))
	await _click(_center(take))
	await wait_seconds(0.7)
	assert_false(_trove().is_open(), "closing after the moment")
	var leaving: Control = _trove().leaving()
	assert_not_null(leaving, "fading out")
	assert_lt(leaving.modulate.a, 1.0)
	await wait_seconds(0.4)
	assert_false(is_instance_valid(leaving), "gone once faded")


## S10: not paced, it opens and closes at once.
func test_not_paced_it_opens_and_closes_at_once() -> void:
	await _open_on_the_elite()
	assert_eq(_trove().fade_seconds, 0.0)
	assert_eq(_trove().hold_seconds, 0.0)

	await _click(_map.node_spot(Walk.trove_ahead(_run)))
	_map.advance(10.0)

	assert_almost_eq(_trove().layer().modulate.a, 1.0, 0.001)
	await wait_process_frames(3)
	var take: Button = _trove().take_button(0)
	await _click(_center(take))
	await _click(_center(take))
	assert_eq(_trove().taken(), 0)
	_trove().advance(0.0)
	assert_false(_trove().is_open())
	assert_null(_trove().leaving())


## S11: a click on an emptied Trove's Node does nothing.
func test_a_click_on_an_emptied_troves_node_does_nothing() -> void:
	await _open_at_the_trove(true)
	await _click(_center(_trove().take_button(1)))
	await _click(_center(_trove().take_button(1)))
	_trove().advance(1.0)
	await wait_process_frames(2)

	assert_false(_map.click_at(_map.node_spot(_run.stage_visit.current)))
	await _click(_map.node_spot(_run.stage_visit.current))
	assert_false(_trove().is_open())
	assert_true(_went_to.is_empty())


## S12: --trove opens the Trove of a debug run, walked to through its Elite Encounter.
func test_the_trove_flag_opens_the_trove_of_a_debug_run() -> void:
	var run_seed: int = Walk.a_run_with_a_trove().run_seed
	var menu: MainMenu = MainMenu.new()
	menu.navigate = func(scene: String) -> void: _went_to.append(scene)
	menu.quit = func() -> void: pass
	menu.arguments = PackedStringArray([TroveWindow.FLAG, "--run-seed=%d" % run_seed])
	add_child_autofree(menu)
	await wait_process_frames(2)

	assert_eq(_went_to, [Screens.STAGE_MAP] as Array[String])
	assert_eq(RunFlow.run.run_seed, run_seed)
	assert_eq(RunFlow.run.stage_visit.node().kind, StageMap.Kind.TROVE)
	assert_not_null(RunFlow.run.trove_offer())


## A debug run with a Trove, begun through RunFlow, standing on the Trove's Elite Encounter,
## won, on a Stage Map in a viewport of its own.
func _open_on_the_elite() -> void:
	_run = Walk.a_run_with_a_trove()
	RunFlow.start(_run)
	RunFlow.finish_intro()
	Walk.to_its_elite(_run)
	await _open_map()


## A debug run with a Trove, begun through RunFlow, standing on the Trove, on a Stage Map in a
## viewport of its own, which opens with the window open; offering Seer's Cuirass, Violent and
## Big Gulp when [param one_of_each].
func _open_at_the_trove(one_of_each: bool = false) -> void:
	_run = _a_run_on_the_trove(one_of_each)
	await _open_map()


func _a_run_on_the_trove(one_of_each: bool) -> Run:
	var run: Run = Walk.a_run_with_a_trove()
	RunFlow.start(run)
	RunFlow.finish_intro()
	Walk.to_its_elite(run)
	run.move_to(Walk.trove_ahead(run))
	RunFlow.arrive()
	if one_of_each:
		Walk.offer_one_of_each(run)
	return run


func _open_map() -> void:
	if _viewport == null or not is_instance_valid(_viewport):
		_viewport = SubViewport.new()
		_viewport.size = Vector2i(StageMapLayout.SCREEN)
		_viewport.gui_disable_input = false
		add_child_autofree(_viewport)
	if _map != null and is_instance_valid(_map):
		_viewport.remove_child(_map)
		_map.queue_free()
	_map = StageMapScreen.new()
	_map.starts_itself = false
	_map.navigate = func(scene: String) -> void: _went_to.append(scene)
	_viewport.add_child(_map)
	_map.size = StageMapLayout.SCREEN
	_map.set_process(false)
	_map.begin(_run)
	_trove().set_process(false)
	await wait_process_frames(3)


func _trove() -> TroveWindow:
	return _map.trove()


## What the run holds and wears, to compare.
func _held() -> Array:
	return [_run.held_armor.worn(), _run.held_armor.kinds(), _run.held_armor.count_of(load(Walk.SEERS_CUIRASS) as Armor),
		_run.held_mods.kinds(), _run.held_mods.count_of(load(Walk.VIOLENT) as Mod), _run.held_potions.all()]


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
