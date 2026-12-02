extends GutTest
## Looking at the top cards of the library on the Encounter Screen (game ADR 0085), as
## Militia Bugler does. As the look resolves, the Look window opens by itself, titled "Look
## at N", with the cards face up in a row, top first, and "Hand" baked into its bottom edge.
## The cards that may be taken glow green; a click selects one, which glows white, and a
## second lets it go; "Hand" flies the selected card into the hand, and then no other may be
## taken. Only the pass button, "Done", answers: the cards taken. The rest fly face down
## onto the Library pile. Undo takes back the card taken. Bugler is a 2/3 costing {0} with
## Militia Bugler's ability (Scenario.bugler()). Mechanist, Faerie Mechanist as a 2/2 flier
## costing {0} (Scenario.mechanist()), puts the rest on the bottom in any order: its row is
## ordered by dragging, as the Surveil window's is, and Done answers that order too.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const Drive := preload("res://tests/ui/encounter/support/drive.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const SCREEN: Vector2 = Vector2(1920, 1080)
const GREEN: Color = Color("#7be36a")
const FLIGHT: float = 0.4

var _presenter: EncounterPresenter
var _screen: EncounterScreen
## The Card Identity of each card in the Hero's library as the look was asked, by object ID.
var _known_card_ids: Dictionary[int, int] = {}


func after_each() -> void:
	# What a redraw replaced is freed at the end of the frame.
	await wait_process_frames(2)


func test_a_look_opens_the_look_window_by_itself_with_the_cards_in_library_order() -> void:
	_open_looking()

	var window: LookWindow = _screen.look_window()
	var asked: ChooseLookedAtCardsDecision = _look()
	assert_true(window.is_open(), "Opened by the look itself.")
	assert_eq(window.title_text(), "Look at 4")
	assert_null(window.close_button(), "It has no close button.")
	assert_eq(window.entries(), asked.card_ids, "Top first.")
	for object_id: int in asked.card_ids:
		var glow: Array[Color] = []
		if asked.candidate_ids.has(object_id):
			glow.append(GREEN)
		assert_eq(BorderEffects.glow_colors(window.face_of(object_id)), glow, "Only a card that may be taken glows.")
	assert_true(window.hand_button().disabled, "Nothing is selected.")
	assert_eq(window.hand_button().text, "Hand")
	assert_eq(_screen.info_panel().prompt_text(),
		"Bugler: you may put a creature card with power 2 or less into your hand. The rest go to the bottom.")
	assert_eq(_screen.pass_button().shown_text(), "Done")
	assert_false(_screen.pass_button().disabled, "Done can always be pressed.")


func test_hand_puts_the_selected_card_into_the_hand_and_answers_nothing() -> void:
	_open_looking()
	var asked: ChooseLookedAtCardsDecision = _look()
	var taken: int = asked.candidate_ids[0]
	var card_id: int = _card_id_of(taken)
	var library: int = _presenter.snapshot().view.library_sizes[HERO]
	var window: LookWindow = _screen.look_window()
	window.card_clicked.emit(taken)

	window.hand_button().pressed.emit()

	assert_false(window.entries().has(taken))
	assert_eq(window.entries().size(), 3)
	assert_true(window.hand_button().disabled, "Nothing is selected now.")
	for object_id: int in window.entries():
		assert_eq(BorderEffects.glow_colors(window.face_of(object_id)), [] as Array[Color], "No other may be taken.")
	assert_true(_presenter.snapshot().decision is ChooseLookedAtCardsDecision, "Nothing answered until Done.")
	assert_eq(_screen.pile_text("hero_library"), "Library (%d)" % (library - 1))
	assert_not_null(_screen.hand_strip().face_of(card_id), "The hand shows it.")


func test_done_gives_the_card_taken_and_the_rest_go_to_the_bottom() -> void:
	_open_looking()
	var asked: ChooseLookedAtCardsDecision = _look()
	var taken: int = asked.candidate_ids[0]
	var card_id: int = _card_id_of(taken)
	var library: int = _presenter.snapshot().view.library_sizes[HERO]
	_screen.look_window().card_clicked.emit(taken)
	_screen.look_window().hand_button().pressed.emit()

	_screen.pass_priority()
	_presenter.wait_until_idle()

	assert_false(_presenter.snapshot().decision is ChooseLookedAtCardsDecision)
	var in_hand: Array[int] = []
	for seen: MmObjectView in _presenter.snapshot().view.hand:
		in_hand.append(seen.card_id)
	assert_true(in_hand.has(card_id))
	assert_not_null(_screen.hand_strip().face_of(card_id))
	assert_eq(_presenter.snapshot().view.library_sizes[HERO], library - 1, "The rest are back in the library.")
	assert_eq(_screen.pile_text("hero_library"), "Library (%d)" % (library - 1))
	assert_false(_screen.look_window().is_open(), "Closed once answered.")


func test_a_card_in_the_window_can_be_pinned() -> void:
	_open_looking()
	var first: int = _look().card_ids[0]
	var face: Control = _screen.look_window().face_of(first)

	assert_eq(_screen.inspectable_at(face.get_global_rect().get_center() - _screen.global_position), first)


func test_a_real_click_selects() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SCREEN)
	add_child_autofree(viewport)
	_open_looking(0.0, viewport)
	var taken: int = _look().candidate_ids[0]
	var window: LookWindow = _screen.look_window()
	var at: Vector2 = window.face_of(taken).get_global_rect().get_center()

	viewport.push_input(Drive.button(true, at))
	viewport.push_input(Drive.button(false, at))

	assert_eq(BorderEffects.glow_colors(window.face_of(taken)), [Color.WHITE] as Array[Color])


func test_in_any_order_a_real_drag_orders_the_row_and_done_puts_the_rest_on_the_bottom_so() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SCREEN)
	add_child_autofree(viewport)
	_open_looking(0.0, viewport, true)
	var cards: Array[int] = _look().card_ids
	var window: LookWindow = _screen.look_window()
	var first: Vector2 = window.face_of(cards[0]).get_global_rect().get_center()
	var second: Vector2 = window.face_of(cards[1]).get_global_rect().get_center()

	viewport.push_input(Drive.button(true, first))
	viewport.push_input(_motion(first + Vector2(20, 0)))
	viewport.push_input(_motion(second + Vector2(20, 0)))
	viewport.push_input(Drive.button(false, second + Vector2(20, 0)))

	var ordered: Array[int] = [cards[1], cards[0], cards[2]]
	assert_eq(window.entries(), ordered, "Dragged past the second card.")
	assert_true(_presenter.snapshot().decision is ChooseLookedAtCardsDecision, "A drag answers nothing.")
	_screen.pass_priority()
	_presenter.wait_until_idle()
	assert_false(_presenter.snapshot().decision is ChooseLookedAtCardsDecision)
	var library: Array = _presenter.snapshot().view.libraries[HERO]
	var bottom: Array[int] = []
	for seen: Variant in library.slice(library.size() - 3):
		bottom.append((seen as MmObjectView).id if seen != null else -1)
	assert_eq(bottom, ordered, "The Hero knows the bottom: leftmost first, rightmost deepest.")


# --- Helpers ---------------------------------------------------------------------------


func _look() -> ChooseLookedAtCardsDecision:
	return _presenter.snapshot().decision as ChooseLookedAtCardsDecision


func _card_id_of(object_id: int) -> int:
	for seen: Variant in _presenter.snapshot().view.libraries[HERO]:
		if seen != null and (seen as MmObjectView).id == object_id:
			return (seen as MmObjectView).card_id
	return _known_card_ids.get(object_id, -1)


func _motion(at: Vector2) -> InputEventMouseMotion:
	var moved: InputEventMouseMotion = InputEventMouseMotion.new()
	moved.position = at
	moved.global_position = at
	moved.button_mask = MOUSE_BUTTON_MASK_LEFT
	return moved


## Opens the screen in the Hero's first main phase holding a Bugler, with at least one card
## that may be taken among the top four of their library once it is cast, casts it, and
## lets its trigger resolve to its look. Cards fly for [param flight_seconds]. With
## [param in_any_order] it holds a Mechanist instead, a Trinket (an artifact costing {0})
## and a Pup among the top three.
func _open_looking(flight_seconds: float = 0.0, parent: Node = null, in_any_order: bool = false) -> void:
	var looker: String = "Mechanist" if in_any_order else "Bugler"
	var deck: Array[MmCardDefinition] = Scenario.cycled([Scenario.mechanist() if in_any_order else Scenario.bugler(),
		Scenario.basic_land("Plains"), Scenario.creature("Pup", 1, 1),
		Scenario.artifact("Trinket", []) if in_any_order else Scenario.creature("Ogre", 3, 3)])
	var chosen: MmEncounterSetup = null
	for encounter_seed: int in range(1, 400):
		var setup: MmEncounterSetup = Scenario.setup_with(deck, Scenario.cycled([]), MmEncounterSetup.StartingPlayerRule.HERO_STARTS, encounter_seed)
		var engine: MmEngine = MmEngine.start(setup)
		Scenario.keep_all(engine)
		if not Scenario.names(engine, engine.hero().hand).has(looker):
			continue
		var top: Array[String] = []
		for card: MmGameObject in engine.hero().library.objects().slice(0, 3 if in_any_order else 4):
			top.append(engine.game_state().characteristics_of(card).name)
		var has_both: bool = top.has("Trinket") and top.has("Pup") if in_any_order \
			else top.has("Ogre") and (top.has("Pup") or top.has("Bugler"))
		if has_both:
			chosen = setup
			break
	assert_not_null(chosen, "No seed gave the needed cards.")
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	if parent == null:
		add_child_autofree(_screen)
	else:
		parent.add_child(_screen)
	_screen.set_process(false)
	_screen.size = SCREEN
	_screen.flight_layer().seconds = flight_seconds
	_presenter = EncounterPresenter.new(chosen, DefaultAnswerAgent.new())
	_presenter.set_auto_passing(false)
	_screen.begin(_presenter)
	_presenter.wait_until_idle()
	if _presenter.snapshot().decision is ChoosePlayOrDrawDecision:
		_presenter.answer(ChoosePlayOrDrawDecision.Choice.PLAY)
		_presenter.wait_until_idle()
	_presenter.answer(KeepOrMulliganDecision.Choice.KEEP)
	_presenter.wait_until_idle()
	for attempt: int in 10:
		if _presenter.snapshot().view.step == MmTurn.Step.PRECOMBAT_MAIN:
			break
		_presenter.pass_priority()
		_presenter.wait_until_idle()
	var snapshot: EncounterSnapshot = _presenter.snapshot()
	var priority: PriorityDecision = snapshot.decision as PriorityDecision
	for index: int in priority.actions.size():
		var cast: CastSpellAction = priority.actions[index] as CastSpellAction
		if cast != null and EncounterSnapshot.name_in(snapshot.view, cast.object_id) == looker:
			assert_eq(_presenter.answer(index), "")
			_presenter.wait_until_idle()
			break
	for attempt: int in 10:
		if _presenter.snapshot().decision is ChooseLookedAtCardsDecision:
			Drive.advance(_screen, FLIGHT * 2.0)
			break
		_presenter.pass_priority()
		_presenter.wait_until_idle()
	assert_true(_presenter.snapshot().decision is ChooseLookedAtCardsDecision, "The look is asked.")
	for seen: Variant in _presenter.snapshot().view.libraries[HERO]:
		if seen != null:
			_known_card_ids[(seen as MmObjectView).id] = (seen as MmObjectView).card_id
