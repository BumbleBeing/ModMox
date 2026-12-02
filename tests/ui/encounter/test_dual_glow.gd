extends GutTest
## Something that offers two kinds of thing glows in both colors: a permanent with a mana
## ability and another ability, or a card in hand that can be cast and has an ability used
## from there. The Glow is split, the first color at the top left.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const Drive := preload("res://tests/ui/encounter/support/drive.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const SIZE: Vector2 = Vector2(120, 100)
const SECONDS: float = 0.2
const PAIR: Array[Color] = [Color.GREEN, Color.BLUE]

var _presenter: EncounterPresenter
var _screen: EncounterScreen


func after_each() -> void:
	await wait_process_frames(2)


func test_letting_go_of_a_card_with_two_kinds_opens_the_option_menu_with_both() -> void:
	_open([_trinket()])
	var card: MmObjectView = _seen(_in_hand("Trinket"))
	var at: Vector2 = _screen.face_of(card.id).position + Vector2(30, 60)

	_screen.press_hand(at, false)
	_screen.drag_to(at + Vector2(0, -400))
	_screen.release_hand(at + Vector2(0, -400))

	assert_true(_screen.option_menu().is_open())
	var words: Array[SymbolLabel] = _screen.option_menu().words()
	assert_eq(words.size(), 2)
	assert_eq([words[0].written(), words[1].written()], ["Cast Trinket", "Cycling {0}"], "The row reads as the ability is printed.")
	_screen.cancel_drag()


func test_letting_go_of_a_card_with_only_an_ability_uses_it() -> void:
	_open([_boulder()])
	var card: MmObjectView = _seen(_in_hand("Boulder"))
	var at: Vector2 = _screen.face_of(card.id).position + Vector2(30, 60)

	_screen.press_hand(at, false)
	_screen.drag_to(at + Vector2(0, -400))
	assert_eq(BorderEffects.glow_colors(_screen.hand_strip().face_of(_screen.hand_strip().held())), [DecisionClicks.bright_color_of(DecisionClicks.Kind.ABILITY)] as Array[Color])
	_screen.release_hand(at + Vector2(0, -400))
	_presenter.wait_until_idle()

	assert_false(_screen.option_menu().is_open(), "One thing to do: no menu.")
	assert_eq(_seen(card.id), null)
	assert_true(_in_graveyard("Boulder"), "It was cycled: discarding it paid for the ability.")


## An artifact costing {0} with cycling {0}: it can be cast and cycled.
func _trinket() -> MmCardDefinition:
	return Scenario.artifact("Trinket", [Scenario.cycling(Scenario.mana_cost(0))])


## A creature costing {9} with cycling {0}: in the first turns it can only be cycled.
func _boulder() -> MmCardDefinition:
	var boulder: MmCardDefinition = Scenario.creature("Boulder", 9, 9, [Scenario.cycling(Scenario.mana_cost(0))])
	boulder.mana_cost = Scenario.mana_cost(9)
	return boulder


## Opens an encounter whose Hero's deck cycles through [param cards], at the Hero's first
## main phase.
func _open(cards: Array[MmCardDefinition], ease_seconds: float = 0.0) -> void:
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.size = Vector2(1920, 1080)
	_screen.set_ease_seconds(ease_seconds)
	var deck: Array[MmCardDefinition] = []
	for index: int in 40:
		deck.append(cards[index % cards.size()])
	_presenter = EncounterPresenter.new(Scenario.setup_with(deck, Scenario.copies(Scenario.vanilla("Card"), 40)), DefaultAnswerAgent.new())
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
			return
		_presenter.pass_priority()
		_presenter.wait_until_idle()


func _in_hand(card_name: String) -> int:
	for card: MmObjectView in _presenter.snapshot().view.hand:
		if card.name == card_name:
			return card.id
	return -1


func _in_graveyard(card_name: String) -> bool:
	for card: MmObjectView in _presenter.snapshot().view.graveyards.get(HERO, []):
		if card.name == card_name:
			return true
	return false


func _seen(object_id: int) -> MmObjectView:
	for card: MmObjectView in _presenter.snapshot().view.hand:
		if card.id == object_id:
			return card
	return null
