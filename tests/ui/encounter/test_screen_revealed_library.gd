extends GutTest
## Courser of Kruphix on the Encounter Screen (engine ADR 0054's addendum, game ADR 0055's
## addendum). While a player plays with the top card of their library revealed, that card
## lies face up on their Library pile, the Hero's and the Villain's alike, with no eye:
## both players see it. A land on top of the Hero's library is played as a card on top is
## cast: the pile glows green, and a click on the card in its window plays it. Courser is a
## 2/4 costing {0} with Courser of Kruphix's abilities; Cub is a 2/2 costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CastingAgent := preload("res://tests/ui/encounter/support/casting_agent.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const VILLAIN: int = MmEncounterSetup.VILLAIN_PLAYER_ID
const SCREEN: Vector2 = Vector2(1920, 1080)
const MINE: String = "hero_library"
const PLAY: Color = Color("#7be36a")

var _presenter: EncounterPresenter
var _screen: EncounterScreen


func after_each() -> void:
	# What a redraw replaced is freed at the end of the frame.
	await wait_process_frames(2)


func test_the_heros_revealed_top_card_lies_face_up_on_the_pile_with_no_eye() -> void:
	_open([Scenario.courser(), _cub(), Scenario.basic_land("Forest")], "Cub")

	_cast("Courser")

	var face: CardFace = _screen.library_top_face(HERO)
	assert_not_null(face)
	assert_eq(face.title_text().shown_text(), "Cub")
	assert_eq(_eyes_on(face), 0, "No eye: the Villain sees it too.")


func test_the_villains_revealed_top_card_lies_face_up_on_their_pile_and_can_be_inspected() -> void:
	_open([_cub()], "Cub", [Scenario.courser(), _cub()])

	_play_to_game_turn(3)

	var top: MmObjectView = _presenter.snapshot().view.libraries[VILLAIN][0] as MmObjectView
	assert_not_null(top, "The Villain's Courser shows the Hero their top card.")
	var face: CardFace = _screen.library_top_face(VILLAIN)
	assert_not_null(face)
	assert_eq(face.title_text().shown_text(), top.name)
	assert_eq(_eyes_on(face), 0)
	assert_eq(_screen.inspectable_at(face.get_global_rect().get_center()), top.id, "It can be pinned like any card the Hero sees.")


func test_a_land_on_top_glows_green_and_is_played_from_its_window() -> void:
	_open([Scenario.courser(), Scenario.basic_land("Forest"), _cub()], "Forest")
	_cast("Courser")
	var top: int = (_presenter.snapshot().view.libraries[HERO][0] as MmObjectView).id

	assert_eq(_screen.pile_glow(MINE), [PLAY] as Array[Color], "Green: a land to play.")
	_screen.pile_catcher(MINE).clicked.emit()
	var window: PileWindow = _screen.pile_window(MINE)
	assert_true(window.is_open())
	assert_eq(BorderEffects.glow_colors(window.face_of(top)), [PLAY] as Array[Color])
	window.catcher_of(top).clicked.emit()
	_presenter.wait_until_idle()

	assert_false(window.is_open(), "Closed with the click that played it.")
	var lands: int = 0
	for permanent: MmObjectView in _presenter.snapshot().view.battlefield:
		if permanent.name == "Forest" and permanent.controller_id == HERO:
			lands += 1
	assert_eq(lands, 1, "Played from the top.")


## A 2/2 creature costing {0}.
func _cub() -> MmCardDefinition:
	return Scenario.creature("Cub", 2, 2)


func _eyes_on(face: CardFace) -> int:
	var eyes: int = 0
	for child: Node in face.get_children():
		if child is SeenEye:
			eyes += 1
	return eyes


## Opens the screen on a seed where the Hero, whose deck cycles through [param cards],
## starts, keeps a hand with the first of them, and has a [param top_name] on top of their
## library, the Villain's deck cycling through [param villain_cards] and the Villain
## casting what it can; then plays to the Hero's first main phase.
func _open(cards: Array[MmCardDefinition], top_name: String, villain_cards: Array[MmCardDefinition] = []) -> void:
	var deck: Array[MmCardDefinition] = Scenario.cycled(cards)
	var chosen: MmEncounterSetup = null
	for encounter_seed: int in range(1, 400):
		var setup: MmEncounterSetup = Scenario.setup_with(deck, Scenario.cycled(villain_cards),
			MmEncounterSetup.StartingPlayerRule.HERO_STARTS, encounter_seed)
		var engine: MmEngine = MmEngine.start(setup)
		Scenario.keep_all(engine)
		var held: Array[String] = Scenario.names(engine, engine.hero().hand)
		var villain_held: Array[String] = Scenario.names(engine, engine.villain().hand)
		if held.has(cards[0].name) and Scenario.top_name(engine, engine.hero()) == top_name \
				and (villain_cards.is_empty() or villain_held.has(villain_cards[0].name)):
			chosen = setup
			break
	assert_not_null(chosen, "No seed gave the needed cards.")
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.size = SCREEN
	var villain_agent: MmAgent = DefaultAnswerAgent.new() if villain_cards.is_empty() else CastingAgent.new()
	_presenter = EncounterPresenter.new(chosen, villain_agent)
	_presenter.set_auto_passing(false)
	_screen.begin(_presenter)
	_presenter.wait_until_idle()
	if _presenter.snapshot().decision is ChoosePlayOrDrawDecision:
		_presenter.answer(ChoosePlayOrDrawDecision.Choice.PLAY)
		_presenter.wait_until_idle()
	_presenter.answer(KeepOrMulliganDecision.Choice.KEEP)
	_presenter.wait_until_idle()
	_play_to_game_turn(1)


## Passes until the Hero's main phase of [param game_turn].
func _play_to_game_turn(game_turn: int) -> void:
	for attempt: int in 60:
		var view: MmPlayerView = _presenter.snapshot().view
		if view.game_turn == game_turn and view.step == MmTurn.Step.PRECOMBAT_MAIN and _presenter.snapshot().decision is PriorityDecision \
				and (_presenter.snapshot().decision as PriorityDecision).player_id == HERO:
			return
		if _presenter.snapshot().decision is DeclareAttackersDecision or _presenter.snapshot().decision is DeclareBlockersDecision:
			_presenter.answer([])
		else:
			_presenter.pass_priority()
		_presenter.wait_until_idle()
	fail_test("Never reached the Hero's main phase of Game Turn %d." % game_turn)


## Casts the card named [param card_name] from the hand and lets it resolve.
func _cast(card_name: String) -> void:
	var snapshot: EncounterSnapshot = _presenter.snapshot()
	var priority: PriorityDecision = snapshot.decision as PriorityDecision
	for index: int in priority.actions.size():
		var cast: CastSpellAction = priority.actions[index] as CastSpellAction
		if cast != null and EncounterSnapshot.name_in(snapshot.view, cast.object_id) == card_name:
			assert_eq(_presenter.answer(index), "")
			_presenter.wait_until_idle()
			while not _presenter.snapshot().view.stack.is_empty():
				_presenter.pass_priority()
				_presenter.wait_until_idle()
			return
	fail_test("No cast of %s." % card_name)
