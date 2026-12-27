extends GutTest
## Choosing cards from the hand (13e-2): which to put on the bottom after keeping, and which
## to discard. The Hero's clicks build the answer, and the order clicked is the order given.

const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const VILLAIN: int = MmEncounterSetup.VILLAIN_PLAYER_ID
const HAND: Array[int] = [11, 12, 13, 14]


func test_it_covers_bottoming_and_discarding_and_nothing_else() -> void:
	assert_true(CardPicks.covers(_bottom(1)))
	assert_true(CardPicks.covers(_discard(1)))
	assert_false(CardPicks.covers(null))
	assert_false(CardPicks.covers(KeepOrMulliganDecision.new(HERO, 0, 0)))
	assert_false(CardPicks.new().is_active())
	assert_true(CardPicks.new(_discard(1)).is_active())
	assert_false(CardPicks.new(KeepOrMulliganDecision.new(HERO, 0, 0)).is_active())


func test_it_is_for_the_decision_it_was_made_for() -> void:
	var decision: ChooseCardsToDiscardDecision = _discard(2)
	var picks: CardPicks = CardPicks.new(decision)

	assert_true(picks.is_for(decision))
	assert_false(picks.is_for(_discard(2)), "Another decision needs new picks.")
	assert_true(CardPicks.new().is_for(null))


func test_cards_are_picked_in_the_order_clicked_and_the_answer_keeps_that_order() -> void:
	var decision: ChooseCardsToBottomDecision = _bottom(2)
	var picks: CardPicks = CardPicks.new(decision)
	assert_false(picks.is_complete())

	assert_true(picks.pick(13))
	assert_false(picks.is_complete())
	assert_true(picks.pick(11))

	assert_true(picks.is_complete())
	assert_eq(picks.picked(), [13, 11] as Array[int])
	assert_eq(picks.answer(), [13, 11], "The last one picked ends up lowest.")
	assert_eq(decision.validate(picks.answer()), "")
	assert_true(picks.is_picked(13))
	assert_false(picks.is_picked(12))


func test_no_more_than_the_count_can_be_picked_and_only_cards_of_the_decision() -> void:
	var picks: CardPicks = CardPicks.new(_discard(2))
	picks.pick(11)
	picks.pick(12)

	assert_false(picks.can_pick(13))
	assert_false(picks.pick(13), "Two are chosen already.")
	assert_eq(picks.picked(), [11, 12] as Array[int])
	var other: CardPicks = CardPicks.new(_discard(2))
	assert_false(other.pick(99), "Not a card of the hand.")
	assert_true(other.pick(11))
	assert_false(other.pick(11), "Already picked.")
	assert_false(CardPicks.new().pick(11), "Nothing is being asked.")


func test_toggling_picks_a_card_and_lets_it_go_again() -> void:
	var picks: CardPicks = CardPicks.new(_discard(2))

	assert_true(picks.toggle(12))
	assert_true(picks.toggle(14))
	assert_true(picks.toggle(12))

	assert_eq(picks.picked(), [14] as Array[int])
	assert_false(picks.toggle(99))
	picks.toggle(11)
	assert_false(picks.toggle(13), "Two are chosen: a third is not picked.")
	assert_eq(picks.picked(), [14, 11] as Array[int])


func test_undo_takes_back_one_click_at_a_time() -> void:
	var picks: CardPicks = CardPicks.new(_discard(2))
	assert_false(picks.can_undo())
	assert_false(picks.undo())
	picks.toggle(12)
	picks.toggle(14)
	picks.toggle(12)

	assert_true(picks.can_undo())
	assert_true(picks.undo())
	assert_eq(picks.picked(), [12, 14] as Array[int], "Letting a card go is a click too.")
	assert_true(picks.undo())
	assert_eq(picks.picked(), [12] as Array[int])
	assert_true(picks.undo())
	assert_eq(picks.picked(), [] as Array[int])
	assert_false(picks.can_undo())


func test_a_click_that_changes_nothing_is_nothing_to_undo() -> void:
	var picks: CardPicks = CardPicks.new(_discard(1))
	picks.pick(11)

	picks.pick(12)
	picks.toggle(13)

	assert_true(picks.undo())
	assert_false(picks.can_undo())


func test_only_several_cards_put_on_the_bottom_have_an_order_that_matters() -> void:
	assert_true(CardPicks.new(_bottom(2)).is_ordered())
	assert_false(CardPicks.new(_bottom(1)).is_ordered())
	assert_false(CardPicks.new(_discard(2)).is_ordered(), "Discarded cards all go at once.")
	assert_true(CardPicks.new(_bottom(1)).is_bottoming())
	assert_false(CardPicks.new(_discard(1)).is_bottoming())
	assert_true(CardPicks.new(_discard(1)).is_discarding())
	assert_false(CardPicks.new().is_discarding())


func test_permanents_for_a_cost_are_picked_and_unpicked_to_the_count() -> void:
	var tapping: ChoosePermanentsDecision = ChoosePermanentsDecision.new(HERO, 20, 2, [3, 4, 6] as Array[int], null)
	var picks: CardPicks = CardPicks.new(tapping)

	assert_true(CardPicks.covers(tapping))
	assert_true(picks.is_picking_permanents())
	assert_false(picks.is_discarding())
	assert_true(picks.toggle(6))
	assert_true(picks.toggle(3))
	assert_false(picks.can_pick(4), "Two is all it asks for.")
	assert_true(picks.is_complete())
	assert_eq(picks.answer(), [6, 3])
	assert_true(picks.toggle(6), "Clicked again, it is let go.")
	assert_false(picks.is_complete())
	assert_true(picks.undo())
	assert_eq(picks.picked(), [6, 3] as Array[int])


func test_up_to_targets_are_picked_on_the_board_and_answer_with_any_number_up_to_most() -> void:
	var candidates: Array[MmReference] = [MmReference.to_object(3), MmReference.to_object(4), MmReference.to_object(6)]
	var decision: ChooseTargetsDecision = ChooseTargetsDecision.new(HERO, 20, 0, candidates, 2)
	var picks: CardPicks = CardPicks.new(decision)
	assert_true(CardPicks.covers(decision))
	assert_true(picks.is_targeting())
	assert_true(picks.is_picking_on_battlefield())
	assert_false(picks.is_picking_permanents(), "Not a cost: nothing is drawn tapped.")
	assert_true(picks.is_complete(), "None is an answer.")
	assert_eq(picks.targets_confirm_text(), "No targets")
	assert_eq(picks.answer(), [])

	assert_true(picks.toggle(6))
	assert_true(picks.toggle(3))

	assert_false(picks.can_pick(4), "Up to two.")
	assert_true(picks.is_complete())
	assert_eq(picks.targets_confirm_text(), "Confirm targets")
	assert_eq(picks.answer(), [2, 0], "Places among the candidates, in the order picked.")
	assert_eq(decision.validate(picks.answer()), "")


func test_up_to_targets_have_nothing_left_to_pick_at_the_most() -> void:
	var candidates: Array[MmReference] = [MmReference.to_object(3), MmReference.to_object(4), MmReference.to_object(6)]
	var picks: CardPicks = CardPicks.new(ChooseTargetsDecision.new(HERO, 20, 0, candidates, 2))

	assert_true(picks.toggle(4))
	assert_false(picks.has_nothing_left_to_pick(), "One more may be picked.")
	assert_true(picks.toggle(6))
	assert_true(picks.has_nothing_left_to_pick())
	assert_true(picks.toggle(6))
	assert_false(picks.has_nothing_left_to_pick(), "Let go, so one more may be picked again.")


func test_up_to_targets_have_nothing_left_to_pick_once_every_candidate_is() -> void:
	var candidates: Array[MmReference] = [MmReference.to_object(3)]
	var picks: CardPicks = CardPicks.new(ChooseTargetsDecision.new(HERO, 20, 0, candidates, 2))
	assert_false(picks.has_nothing_left_to_pick())

	assert_true(picks.toggle(3))

	assert_true(picks.has_nothing_left_to_pick(), "Up to two, but only one could be targeted.")


func test_one_or_two_targets_wait_for_one_before_they_can_be_confirmed() -> void:
	# Engine ADR 0014's third addendum: the pass button reads "Confirm targets", greyed, until
	# one is picked.
	var candidates: Array[MmReference] = [MmReference.to_object(3), MmReference.to_object(4)]
	var decision: ChooseTargetsDecision = ChooseTargetsDecision.new(HERO, 20, 0, candidates, 2, 1)
	var picks: CardPicks = CardPicks.new(decision)
	assert_false(picks.is_complete(), "None is no answer.")
	assert_eq(picks.targets_confirm_text(), "Confirm targets")

	assert_true(picks.toggle(4))

	assert_true(picks.is_complete())
	assert_eq(decision.validate(picks.answer()), "")


func test_a_player_is_picked_apart_from_a_permanent_whose_id_is_the_same_number() -> void:
	# Forked Bolt's "one or two targets" (engine ADR 0115's third addendum): the Villain is
	# player 1, and a permanent may be object 1.
	var candidates: Array[MmReference] = [MmReference.to_player(HERO), MmReference.to_player(VILLAIN), MmReference.to_object(1)]
	var decision: ChooseTargetsDecision = ChooseTargetsDecision.new(HERO, 20, 0, candidates, 2, 1)
	var picks: CardPicks = CardPicks.new(decision)
	assert_true(picks.is_player_candidate(VILLAIN))
	assert_true(picks.is_candidate(1))

	assert_true(picks.toggle_player(VILLAIN))

	assert_true(picks.is_player_picked(VILLAIN))
	assert_false(picks.is_picked(1), "Object 1 is not the Villain.")
	assert_eq(picks.picked_count(), 1)
	assert_true(picks.is_complete())
	assert_true(picks.toggle(1))
	assert_true(picks.has_nothing_left_to_pick())
	assert_false(picks.can_pick_player(HERO), "One or two.")
	assert_eq(picks.answer(), [1, 2], "Places among the candidates, in the order picked.")
	assert_eq(decision.validate(picks.answer()), "")
	assert_true(picks.undo())
	assert_true(picks.toggle_player(VILLAIN), "Clicked again, the Villain is let go.")
	assert_eq(picks.picked_count(), 0)

func _bottom(count: int) -> ChooseCardsToBottomDecision:
	return ChooseCardsToBottomDecision.new(HERO, count, HAND)


func _discard(count: int) -> ChooseCardsToDiscardDecision:
	return ChooseCardsToDiscardDecision.new(HERO, count, HAND)


func test_a_search_may_be_answered_with_any_number_up_to_the_most_and_says_what_it_finds() -> void:
	var view: MmPlayerView = MmPlayerView.new()
	var forest: MmObjectView = MmObjectView.new()
	forest.id = 11
	forest.name = "Forest"
	view.libraries[0] = [forest, null]
	var search: ChooseCardsInLibraryDecision = ChooseCardsInLibraryDecision.new(0, 5, [11, 12, 13] as Array[int], 2, null, true)
	var picks: CardPicks = CardPicks.new(search)

	assert_true(CardPicks.covers(search))
	assert_true(picks.is_searching())
	assert_true(picks.is_complete(), "Finding nothing answers (CR 701.23b).")
	assert_eq(picks.search_confirm_text(view), "Find nothing")
	assert_true(picks.toggle(11))
	assert_eq(picks.search_confirm_text(view), "Find Forest")
	assert_true(picks.toggle(12))
	assert_false(picks.can_pick(13), "No more than two.")
	assert_true(picks.is_complete())
	assert_eq(picks.search_confirm_text(view), "Find 2 cards")
	assert_eq(picks.answer(), [11, 12])
