extends GutTest
## The Encounter Screen draws its Backdrop once, behind everything, under a dim layer that
## keeps the board readable over any picture (ADR 0035).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const SCREEN: Vector2 = Vector2(1920, 1080)

var _presenter: EncounterPresenter
var _screen: EncounterScreen


func after_each() -> void:
	# What a redraw replaced is freed at the end of the frame.
	await wait_process_frames(2)


func test_the_backdrop_and_its_dim_layer_take_no_clicks() -> void:
	_open()

	_screen.show_backdrop("blue")

	assert_eq(_screen.backdrop().mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(_screen.backdrop_dimmer().mouse_filter, Control.MOUSE_FILTER_IGNORE)


func _open() -> void:
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.size = SCREEN
	var cards: Array[MmCardDefinition] = Scenario.copies(Scenario.basic_land("Forest"), 40)
	_presenter = EncounterPresenter.new(Scenario.setup_with(cards, Scenario.copies(Scenario.vanilla("Card"), 40)), DefaultAnswerAgent.new())
	_presenter.set_auto_passing(false)
	_screen.begin(_presenter)
	_presenter.wait_until_idle()
	if _presenter.snapshot().decision is ChoosePlayOrDrawDecision:
		_presenter.answer(ChoosePlayOrDrawDecision.Choice.PLAY)
		_presenter.wait_until_idle()
