extends GutTest
## H2: what a Tournament scores an encounter for one contender (ADR 0123). A win is 1 and its
## Speed Bonus, which is a quarter of a win on Game Turn 8 or sooner and falls evenly to
## nothing on Game Turn 30. A loss scores the negative of the win, and a draw scores nothing.


func test_a_win_on_game_turn_8_or_sooner_scores_a_quarter_more() -> void:
	assert_almost_eq(TournamentScore.of_encounter(Tournament.FIRST, Tournament.FIRST, 8), 1.25, 0.000001)
	assert_almost_eq(TournamentScore.of_encounter(Tournament.FIRST, Tournament.FIRST, 3), 1.25, 0.000001)


func test_the_speed_bonus_falls_evenly_to_nothing_on_game_turn_30() -> void:
	# Game Turn 19 is halfway from 8 to 30: (30 - 19) / 22 of a quarter.
	assert_almost_eq(TournamentScore.speed_bonus(19), 0.125, 0.000001)
	assert_almost_eq(TournamentScore.speed_bonus(30), 0.0, 0.000001)
	assert_almost_eq(TournamentScore.speed_bonus(47), 0.0, 0.000001)
	assert_almost_eq(TournamentScore.of_encounter(Tournament.SECOND, Tournament.SECOND, 30), 1.0, 0.000001)


func test_a_loss_scores_the_negative_of_the_win_and_a_draw_nothing() -> void:
	assert_almost_eq(TournamentScore.of_encounter(Tournament.SECOND, Tournament.FIRST, 19), -1.125, 0.000001)
	assert_almost_eq(TournamentScore.of_encounter(Tournament.NOBODY, Tournament.FIRST, 12), 0.0, 0.000001)
	assert_almost_eq(TournamentScore.of_encounter(Tournament.NOBODY, Tournament.SECOND, 12), 0.0, 0.000001)
