extends GutTest
## The Chaos Node's scene (milestone 27), driven by real mouse events: CN7 and CN12, a Choice
## that cannot be taken is off and takes no click; CN9, a click on one that can be taken makes
## it, its Consequences applying at once on the run and the Run Bar; CN10, its Choices give way
## to one button reading the Choice's own word; CN13, that button returns to the Stage Map, or
## after a fight opens the Deckbox; CN18, a Choice that needs a card opens the Collection Window,
## confirming makes the Choice and closing leaves it unanswered; and DR7 on the screen, the
## Deckbox button is off until a Choice is made.

const Sample := preload("res://tests/support/dilemma_sample.gd")
const Walk := preload("res://tests/support/chaos_walk.gd")

var _viewport: SubViewport = null
var _screen: ChaosScreen = null
var _run: Run = null
var _went_to: Array[String] = []


func before_each() -> void:
	RunFlow.clear()
	_went_to.clear()


func after_each() -> void:
	RunFlow.clear()
	RunFlow.use_storage("", "")


## CN9 and CN10: a click on a Choice makes it, gold and Hearts changing on the run and the Run
## Bar at once, and one button reading its own word stands where the Choices stood.
func test_a_click_on_a_choice_makes_it() -> void:
	var dilemma: Dilemma = Sample.dilemma("Gifts", [
		Sample.choice("Take the purse", [Sample.gold(40), Sample.hearts(1)]), Sample.choice("Walk on")])
	dilemma.choices[0].falls[0].button = "Onward"
	await _open([dilemma])
	_run.hearts = 2
	var gold: int = _run.gold

	await _click(_center(_screen.choice_buttons()[0]))

	assert_eq(_run.gold, gold + 40)
	assert_eq(_run.hearts, 3)
	assert_eq(_screen.bar().gold_text(), str(_run.gold))
	assert_eq(_screen.bar().hearts_shown(), [true, true, true] as Array[bool])
	assert_eq(_screen.choice_buttons(), [] as Array[Button])
	assert_not_null(_screen.answer_button())
	assert_eq(str(_screen.answer_button().get_meta(&"words")), "Onward")


## CN7 and CN12: a Choice that would cost gold not held is off, and a click on it does nothing.
func test_a_choice_that_cannot_be_taken_is_off_and_takes_no_click() -> void:
	var dilemma: Dilemma = Sample.dilemma("Toll", [Sample.choice("Pay", [Sample.gold(-500)]), Sample.choice("Walk on")])
	await _open([dilemma])

	assert_true(_screen.choice_buttons()[0].disabled)
	assert_false(_screen.choice_buttons()[1].disabled)
	await _click(_center(_screen.choice_buttons()[0]))
	assert_true(_run.chaos_visit().is_unanswered())


## CN13: the one button returns to the Stage Map, the Chaos Node passed.
func test_the_button_returns_to_the_stage_map() -> void:
	await _open([_one("Grove")])

	await _click(_center(_screen.choice_buttons()[0]))
	await _click(_center(_screen.answer_button()))

	assert_eq(_went_to, [Screens.STAGE_MAP] as Array[String])
	assert_false(_run.stage_visit.choices().is_empty(), "the Hero may move on")


## CN13: after a Choice that fights a Unique Villain, the button opens the Deckbox against it.
func test_after_a_fight_the_button_opens_the_deckbox() -> void:
	var villain: Villain = Villain.new()
	villain.copies_hero = true
	var dilemma: Dilemma = Sample.dilemma("Mirror", [Sample.choice("Fight", [Sample.fight(villain)]), Sample.choice("Walk")])
	await _open([dilemma])

	await _click(_center(_screen.choice_buttons()[0]))
	await _click(_center(_screen.answer_button()))

	assert_eq(_went_to, [Screens.DECKBOX] as Array[String])
	assert_true(RunFlow.villain.copies_hero, "The Doppelganger")


## DR7: the Run Bar's Deckbox button is off until a Choice is made.
func test_the_deckbox_is_off_until_a_choice_is_made() -> void:
	await _open([_one("Grove")])

	assert_true(_screen.bar().button(RunBar.DECKBOX).disabled)
	await _click(_center(_screen.choice_buttons()[0]))
	assert_false(_screen.bar().button(RunBar.DECKBOX).disabled)


## CN18: a Choice that needs a card opens the Collection Window titled "Lose a Card"; closing it
## leaves the Dilemma unanswered, and confirming a card makes the Choice with it.
func test_a_choice_that_needs_a_card_opens_the_collection_window() -> void:
	var dilemma: Dilemma = Sample.dilemma("Toll", [Sample.choice("Pay with a card", [Sample.card_lost(true)])])
	await _open([dilemma])

	await _click(_center(_screen.choice_buttons()[0]))
	var window: CollectionWindow = _screen.collection_window()
	assert_not_null(window)
	assert_eq(window.title_text(), "Lose a Card")
	assert_eq(window.confirm_words(), "Lose")
	assert_true(window.confirm_button().disabled, "off until a card is selected")
	await _click(_center(window.close_button()))
	assert_true(_run.chaos_visit().is_unanswered(), "closing leaves it unanswered")

	await _click(_center(_screen.choice_buttons()[0]))
	window = _screen.collection_window()
	await wait_process_frames(6)
	var card: DeckbuilderCard = window.shown_cards()[0]
	await _click(_center(window.cell_of(card)))
	await _click(_center(window.confirm_button()))
	await wait_process_frames(2)

	assert_false(_run.chaos_visit().is_unanswered())
	assert_false(_run.collection.owns(card))


## CN18: for a Hex, a card it is not applicable to is gray.
func test_a_card_the_hex_cannot_go_on_is_gray() -> void:
	var mundane: Mod = load(Sample.MUNDANE) as Mod
	var dilemma: Dilemma = Sample.dilemma("Curse", [Sample.choice("Accept it", [Sample.mod_on_card(mundane, true)])])
	await _open([dilemma])

	await _click(_center(_screen.choice_buttons()[0]))
	var window: CollectionWindow = _screen.collection_window()

	assert_eq(window.title_text(), "Choose a Card for the Hex")
	for card: DeckbuilderCard in window.shown_cards():
		assert_eq(window.is_gray(card), not mundane.is_applicable_to(card), card.card_name())


func _one(title: String) -> Dilemma:
	return Sample.dilemma(title, [Sample.choice("Rest", [Sample.hearts(1)])])


## A debug run walked through RunFlow onto a Chaos Node holding one of [param dilemmas], its
## scene open in a viewport of its own, so that real events reach it.
func _open(dilemmas: Array[Dilemma]) -> void:
	var saved: Array[Dilemma] = []
	for dilemma: Dilemma in dilemmas:
		saved.append(Sample.saved(dilemma))
	_run = Walk.a_run_with_chaos(saved)
	_run.gold = 100
	RunFlow.start(_run)
	RunFlow.finish_intro()
	Walk.to_the_chaos(_run)
	assert_eq(RunFlow.arrive(), RunFlow.Screen.CHAOS)
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1920, 1080)
	_viewport.gui_disable_input = false
	add_child_autofree(_viewport)
	_screen = ChaosScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	_viewport.add_child(_screen)
	_screen.size = Vector2(1920, 1080)
	_screen.begin(_run)
	await wait_process_frames(3)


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
	await wait_process_frames(3)


func _center(control: Control) -> Vector2:
	assert_not_null(control)
	return control.get_global_rect().get_center()
