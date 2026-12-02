extends GutTest
## What the opening-hand overlay says (13e-2): who chooses, who plays first, how many
## mulligans have cost a card, what the buttons read and what the Villain has decided.

const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const VILLAIN: int = MmEncounterSetup.VILLAIN_PLAYER_ID
const Frame := OpeningHand.Frame


func test_it_covers_the_three_pregame_decisions() -> void:
	assert_true(OpeningHand.covers(ChoosePlayOrDrawDecision.new(HERO)))
	assert_true(OpeningHand.covers(KeepOrMulliganDecision.new(HERO, 0, 0)))
	assert_true(OpeningHand.covers(ChooseCardsToBottomDecision.new(HERO, 1, [1, 2] as Array[int])))
	assert_false(OpeningHand.covers(ChooseCardsToDiscardDecision.new(HERO, 1, [1, 2] as Array[int])))
	assert_false(OpeningHand.covers(null))


func test_it_is_closed_before_anything_is_shown_and_once_the_first_turn_begins() -> void:
	var opening: OpeningHand = OpeningHand.new()
	assert_eq(opening.frame(), Frame.CLOSED)
	assert_false(opening.is_open())

	opening.read(_snapshot(KeepOrMulliganDecision.new(HERO, 0, 0)))
	assert_true(opening.is_open())

	var playing: EncounterSnapshot = _snapshot(null)
	playing.view.game_turn = 1
	opening.read(playing)
	assert_eq(opening.frame(), Frame.CLOSED)
	var over: EncounterSnapshot = _snapshot(KeepOrMulliganDecision.new(HERO, 0, 0))
	over.view.is_over = true
	opening.read(over)
	assert_false(opening.is_open(), "A concession in the pregame ends it.")


func test_the_chooser_is_asked_to_play_or_draw_and_told_how_they_came_to_choose() -> void:
	var opening: OpeningHand = OpeningHand.new()

	opening.read(_snapshot(ChoosePlayOrDrawDecision.new(HERO, true)))
	assert_eq(opening.frame(), Frame.PLAY_OR_DRAW)
	assert_eq(opening.heading(), "You won the coin flip")
	assert_eq(opening.under_heading(), "", "Nobody plays first yet.")

	opening.read(_snapshot(ChoosePlayOrDrawDecision.new(HERO, false)))
	assert_eq(opening.heading(), "You choose", "The setup named the Hero (ADR 0011).")


func test_the_first_hand_has_no_heading_and_keeps_all_it_holds() -> void:
	var opening: OpeningHand = OpeningHand.new()

	opening.read(_snapshot(KeepOrMulliganDecision.new(HERO, 0, 0), [], 7))

	assert_eq(opening.frame(), Frame.KEEP_OR_MULLIGAN)
	assert_eq(opening.heading(), "")
	assert_eq(opening.keep_text(), "Keep 7")
	assert_eq(opening.mulligan_text(), "Mulligan")


func test_bottoming_says_how_many_cards_and_how_their_order_is_read() -> void:
	var opening: OpeningHand = OpeningHand.new()
	var hand: Array[int] = [1, 2, 3]
	opening.read(_snapshot(KeepOrMulliganDecision.new(HERO, 2, 2), [StartingPlayerEvent.new(HERO)], 3))

	opening.read(_snapshot(ChooseCardsToBottomDecision.new(HERO, 2, hand), [], 3))
	assert_eq(opening.frame(), Frame.BOTTOM)
	assert_eq(opening.heading(), "Put 2 cards on the bottom")
	assert_eq(opening.under_heading(), "The last card clicked -> bottom of library")

	opening.read(_snapshot(ChooseCardsToBottomDecision.new(HERO, 1, hand), [], 3))
	assert_eq(opening.heading(), "Put 1 card on the bottom")
	assert_eq(opening.under_heading(), "You play first", "One card has no order to explain.")


func _snapshot(decision: MmPendingDecision, events: Array = [], hand_size: int = 0, villain_hand_size: int = 7) -> EncounterSnapshot:
	var snapshot: EncounterSnapshot = EncounterSnapshot.new()
	snapshot.view = MmPlayerView.new()
	snapshot.view.viewer_id = HERO
	for index: int in hand_size:
		var seen: MmObjectView = MmObjectView.new()
		seen.id = index + 1
		seen.card_id = index + 101
		snapshot.view.hand.append(seen)
	snapshot.view.hand_sizes = {HERO: hand_size, VILLAIN: villain_hand_size}
	snapshot.decision = decision
	snapshot.events.assign(events)
	return snapshot
