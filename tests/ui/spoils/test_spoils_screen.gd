extends GutTest
## The Spoils screen (milestone 18, signed off as prototypes/spoils_screen): "Found Items",
## the gold won on parchment, any Item beside it (milestone 24), a Card Face for each card won
## glowing its Rarity, the reveal, and Continue on to the Stage Map.

const SCREEN: Vector2 = Vector2(1920, 1080)
const BIG_GULP: String = "res://content/potions/big_gulp.tres"
const STRONG: String = "res://content/mods/strong.tres"
const LIONSGUARD_HELM: String = "res://content/armor/lionsguard_helm.tres"

var _run: Run
var _screen: SpoilsScreen
var _went_to: Array[String] = []


func before_each() -> void:
	_went_to = []
	RunFlow.clear()
	_run = Run.debug(7)
	RunFlow.start(_run)
	RunFlow.finish_intro()


func after_each() -> void:
	RunFlow.clear()
	await wait_process_frames(2)


## Wins the first encounter on the first choices from the Start Node.
func _win_an_encounter() -> void:
	while not _run.stage_visit.must_play():
		if _run.stage_visit.must_take():
			_run.take_from_trove(0)
		_run.move_to(_run.stage_visit.choices()[0])
	RunFlow.arrive()
	assert_eq(RunFlow.finish_encounter(true), RunFlow.Screen.SPOILS)


## Walks to the Boss, winning every encounter, and beats it.
func _beat_the_boss() -> void:
	while _run.stage_visit.node().kind != StageMap.Kind.BOSS:
		if _run.stage_visit.must_play():
			_run.record_encounter(true)
		else:
			if _run.stage_visit.must_take():
				_run.take_from_trove(0)
			_run.move_to(_run.stage_visit.choices()[0])
	RunFlow.arrive()
	assert_eq(RunFlow.finish_encounter(true), RunFlow.Screen.SPOILS)


## Opens the screen in a viewport of its own, so that a pushed click reaches it as a real
## one does.
func _open(paced: bool = false) -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SCREEN)
	viewport.gui_disable_input = false
	add_child_autofree(viewport)
	_screen = SpoilsScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	_screen.is_paced = paced
	_screen.game_speed = GameSpeed.Speed.BLAZING
	viewport.add_child(_screen)
	_screen.size = SCREEN
	_screen.set_process(false)
	_screen.begin(_run)
	await wait_process_frames(2)


## S1: after a win the screen reads "Found Items", shows the gold won and a Card Face for
## each card won, in order, and an Item panel only when the win paid an Item (milestone 24).
func test_the_screen_shows_what_the_win_paid() -> void:
	_win_an_encounter()
	await _open()
	var paid: Spoils = _run.last_spoils

	assert_eq(_screen.heading(), "Found Items")
	assert_eq(_screen.gold_text(), "+%d" % paid.gold)
	var names: Array[String] = []
	for card: MmRunCard in paid.cards:
		names.append(card.base.name)
	assert_eq(_screen.card_names(), names)
	assert_eq(_screen.card_faces().size(), paid.cards.size())
	assert_eq(_screen.item_panel() != null, paid.item != null)


## S2 and IS1: with no Item the gold panel stands alone, centered on the window.
func test_the_gold_alone_is_centered() -> void:
	_win_an_encounter()
	_run.last_spoils.item = null
	await _open()

	var gold: Rect2 = _screen.gold_panel().get_global_rect()
	var window: Rect2 = _screen.window().get_global_rect()
	assert_almost_eq(gold.get_center().x, window.get_center().x, 1.0)


## The window is edged in the Steel Rim, as every window standing over a screen is.
func test_the_window_is_edged_in_the_steel_rim() -> void:
	_win_an_encounter()
	await _open()

	var window: Control = _screen.window()
	var face: StyleBoxTexture = window.get_theme_stylebox("panel") as StyleBoxTexture
	assert_eq(window.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_eq(face.texture.get_image().get_data(), WindowLook.plate(int(window.size.y)).texture.get_image().get_data())


## S3: each card glows its Rarity's color, the Inspector's.
func test_each_card_glows_its_raritys_color() -> void:
	_beat_the_boss()
	await _open()

	var faces: Array[CardFace] = _screen.card_faces()
	for index: int in faces.size():
		var rarity: MmCardDefinition.Rarity = _run.last_spoils.cards[index].base.rarity
		assert_eq(BorderEffects.glow_colors(faces[index]), [Inspector.glow_of(rarity)] as Array[Color])


## S4: while the reveal plays, Continue cannot be clicked; once it ends, the count reads the
## gold won and Continue opens the Stage Map.
func test_continue_works_only_once_the_reveal_is_over() -> void:
	_win_an_encounter()
	await _open(true)

	assert_true(_screen.is_revealing())
	_screen.advance(0.4)
	assert_true(_screen.is_revealing())
	assert_ne(_screen.gold_text(), "+%d" % _run.last_spoils.gold, "the count is still going up")
	await _click(_screen.continue_button())
	assert_eq(_went_to, [] as Array[String])

	_screen.advance(10.0)
	assert_false(_screen.is_revealing())
	assert_eq(_screen.gold_text(), "+%d" % _run.last_spoils.gold)
	await _click(_screen.continue_button())
	assert_eq(_went_to, [Screens.STAGE_MAP] as Array[String])


## S5: a click during the reveal ends it at once.
func test_a_click_during_the_reveal_ends_it() -> void:
	_win_an_encounter()
	await _open(true)
	_screen.advance(0.2)
	assert_true(_screen.is_revealing())

	await _click(_screen.window())

	assert_false(_screen.is_revealing())
	assert_eq(_screen.gold_text(), "+%d" % _run.last_spoils.gold)
	for face: CardFace in _screen.card_faces():
		assert_true(face.is_visible_in_tree(), "every card is face up")
	assert_eq(_went_to, [] as Array[String], "the click only ends the reveal")


## S6: Continue opens the Stage Map, whose Run Bar shows the gold paid.
func test_continue_opens_the_stage_map_with_the_gold() -> void:
	_win_an_encounter()
	var paid: int = _run.last_spoils.gold
	await _open()

	await _click(_screen.continue_button())

	assert_eq(_went_to, [Screens.STAGE_MAP] as Array[String])
	var map: StageMapScreen = StageMapScreen.new()
	map.starts_itself = false
	add_child_autofree(map)
	map.size = SCREEN
	map.set_process(false)
	map.begin(_run)
	assert_eq(map.run_bar().gold_text(), str(paid))


## S6: after a Boss before the fifth, Continue opens the next Tier's Stage Intro
## (milestone 19), its Stage entered, when a Ready Stage stands there (milestone 29).
func test_after_a_boss_continue_opens_the_next_tiers_stage_intro() -> void:
	_run = Run.debug(7, null, Run.FIRST_TIER, ContentStages.all())
	RunFlow.start(_run)
	RunFlow.finish_intro()
	_beat_the_boss()
	await _open()

	await _click(_screen.continue_button())

	assert_null(_screen.go_on_dialog(), "Nothing is asked.")
	assert_eq(_went_to, [Screens.STAGE_INTRO] as Array[String])
	assert_eq(_run.stage_visit.tier, 2)


## KS1 (milestone 29): when no Ready Stage is left at the next Tier, Continue asks in a dialog
## drawn as the main menu's are, and goes nowhere yet.
func test_with_no_ready_stage_ahead_continue_asks_whether_to_go_on() -> void:
	_beat_the_boss()
	await _open()

	await _click(_screen.continue_button())

	assert_eq(_went_to, [] as Array[String])
	var dialog: MenuDialog = _screen.go_on_dialog()
	assert_not_null(dialog)
	assert_eq(dialog.title_text(), "Coming Soon")
	assert_eq(dialog.body_text(), "Go on to the next stage, or end the run?")
	assert_not_null(dialog.button("Next Stage"))
	assert_not_null(dialog.button("End Run"))
	assert_lt(dialog.button("Next Stage").global_position.x, dialog.button("End Run").global_position.x,
			"Next Stage stands on the left.")
	assert_true(dialog.get_global_rect().encloses(_screen.get_global_rect()), "It dims the whole screen.")


## KS2: Next Stage opens the drawn Stage's Stage Intro at the next Tier.
func test_next_stage_opens_the_stage_intro_at_the_next_tier() -> void:
	_beat_the_boss()
	await _open()
	await _click(_screen.continue_button())

	await _click(_screen.go_on_dialog().button("Next Stage"))

	assert_eq(_went_to, [Screens.STAGE_INTRO] as Array[String])
	assert_eq(_run.stage_visit.tier, 2)
	assert_eq(_run.stages_beaten().size(), 1)


## KS2: End Run opens Run Won, the run won.
func test_end_run_opens_run_won() -> void:
	_beat_the_boss()
	await _open()
	await _click(_screen.continue_button())

	await _click(_screen.go_on_dialog().button("End Run"))

	assert_eq(_went_to, [Screens.RUN_WON] as Array[String])
	assert_true(_run.is_won())


## S7: the ground is the Stage Intro's: the Stage's own color, or the slate.
func test_the_ground_is_the_stage_intros() -> void:
	_win_an_encounter()
	await _open()

	assert_eq(_screen.ground_color(), StageIntro.ground_of(_run.stage_visit.stage))


## S8: --spoils (with --run-seed=, --stage= and --rank=) opens the Spoils screen of a debug
## run's win at that Rank.
func test_the_flag_wins_at_the_rank_asked_for() -> void:
	for rank: String in ["lesser", "elite", "boss"]:
		# Run Seed 2's red Stage has Elites (1's has none).
		var run: Run = SpoilsScreen.debug_run_from(["--spoils", "--run-seed=2", "--stage=red", "--rank=" + rank])
		assert_not_null(run.last_spoils, rank)
		assert_eq(run.stage_visit.stage.backdrop(), "red")
		assert_eq(run.stage_visit.node().kind, SpoilsScreen.RANKS[rank], rank)
	assert_eq(SpoilsScreen.FLAG, "--spoils")


## S8: where the Stage has no Node of the Rank asked for, the flag wins at the Boss.
func test_the_flag_wins_at_the_boss_when_no_node_of_the_rank_lies_ahead() -> void:
	var run: Run = SpoilsScreen.debug_run_from(["--spoils", "--run-seed=1", "--stage=red", "--rank=elite"])
	assert_eq(run.stage_visit.node().kind, StageMap.Kind.BOSS)
	assert_not_null(run.last_spoils)


## IS1 (milestone 24): with an Item its panel stands beside the gold's, both 320 pixels wide
## and 24 apart, centered on the window as a pair.
func test_the_item_stands_beside_the_gold() -> void:
	_win_an_encounter()
	_run.last_spoils.item = load(BIG_GULP)
	await _open()

	var gold: Rect2 = _screen.gold_panel().get_global_rect()
	var item: Rect2 = _screen.item_panel().get_global_rect()
	assert_almost_eq(gold.size.x, 320.0, 0.5)
	assert_almost_eq(item.size.x, 320.0, 0.5)
	assert_almost_eq(item.position.x - gold.end.x, 24.0, 0.5)
	assert_almost_eq((gold.position.x + item.end.x) / 2.0, _screen.window().get_global_rect().get_center().x, 1.0)


## IS2: a Potion shows its Potion Icon on its Rarity's plate at twice its size, its name and
## "Common Potion".
func test_a_potion_shows_its_icon_name_and_type_line() -> void:
	_win_an_encounter()
	var potion: MmCardDefinition = load(BIG_GULP)
	_run.last_spoils.item = potion
	await _open()

	var picture: Control = _screen.item_picture()
	assert_true(picture is PotionArt)
	assert_eq(picture.size, Vector2.ONE * SpoilsScreen.ITEM_TILE)
	assert_eq(SpoilsScreen.ITEM_TILE, 32 * 2 + 2 * 2, "The icon at twice its size, an art pixel of plate round it.")
	assert_eq(_screen.item_name(), "Big Gulp")
	assert_eq(_screen.item_type_line(), "Common Potion")


## IS2: a Mod shows its Mod Icon in its Rarity's color, still, at twice its size, its name and
## the type line the Satchel gives it.
func test_a_mod_shows_its_icon_name_and_type_line() -> void:
	_win_an_encounter()
	var mod: Mod = load(STRONG)
	_run.last_spoils.item = mod
	await _open()

	var picture: Control = _screen.item_picture()
	assert_true(picture is ModIcon)
	var still: ModIcon = ModIcon.still(mod.rarity)
	assert_eq((picture as ModIcon).texture, still.texture)
	still.free()
	assert_eq(picture.size, Vector2.ONE * 64.0)
	assert_eq(_screen.item_name(), mod.name)
	assert_eq(_screen.item_type_line(), SatchelEntries.entry_of(mod).type_line)


## IS2: an Armor shows its Armor Icon with no ground at twice its size, its name and its Armor
## Slot.
func test_an_armor_shows_its_icon_name_and_slot() -> void:
	_win_an_encounter()
	var armor: Armor = load(LIONSGUARD_HELM)
	_run.last_spoils.item = armor
	await _open()

	var picture: Control = _screen.item_picture()
	assert_false(picture is PotionArt)
	assert_eq((picture as TextureRect).texture, armor.icon)
	assert_eq(picture.size, Vector2.ONE * 64.0)
	assert_eq(_screen.item_name(), armor.name)
	assert_eq(_screen.item_type_line(), "Helm")


## IS3: in the reveal the Item fades in at 0.4 seconds over 0.15, and a click during the
## reveal shows it at once.
func test_the_item_fades_in_with_the_reveal() -> void:
	_win_an_encounter()
	_run.last_spoils.item = load(BIG_GULP)
	await _open(true)

	_screen.advance(0.39)
	assert_almost_eq(_screen.item_panel().modulate.a, 0.0, 0.01)
	_screen.advance(0.085)
	assert_almost_eq(_screen.item_panel().modulate.a, 0.5, 0.05)
	_screen.advance(0.1)
	assert_almost_eq(_screen.item_panel().modulate.a, 1.0, 0.01)


func test_a_click_during_the_reveal_shows_the_item_at_once() -> void:
	_win_an_encounter()
	_run.last_spoils.item = load(BIG_GULP)
	await _open(true)
	_screen.advance(0.1)

	await _click(_screen.window())

	assert_almost_eq(_screen.item_panel().modulate.a, 1.0, 0.01)


## IS4: hovering over the Item does nothing: nothing in its panel takes the mouse.
func test_hovering_over_the_item_does_nothing() -> void:
	_win_an_encounter()
	_run.last_spoils.item = load(BIG_GULP)
	await _open()

	var pending: Array[Node] = [_screen.item_panel()]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is Control:
			assert_ne((node as Control).mouse_filter, Control.MOUSE_FILTER_STOP, str(node))
			assert_eq((node as Control).tooltip_text, "", str(node))
		pending.append_array(node.get_children())


## IS5: the flag's Boss win pays an Item, for a picture of it.
func test_the_flags_boss_win_pays_an_item() -> void:
	var run: Run = SpoilsScreen.debug_run_from(["--spoils", "--run-seed=7", "--rank=boss"])

	assert_eq(run.stage_visit.node().kind, StageMap.Kind.BOSS)
	assert_not_null(run.last_spoils.item)


## A real click on the middle of [param target], through the input pipeline.
func _click(target: Control) -> void:
	var spot: Vector2 = target.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = spot
		click.global_position = spot
		_screen.get_viewport().push_input(click)
	await wait_process_frames(1)
