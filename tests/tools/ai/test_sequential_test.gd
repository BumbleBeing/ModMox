extends GutTest
## H3: the sequential test a Tournament decides by (ADR 0123) reaches the verdicts worked out
## by hand below, and one still undecided at 4,000 seeds is inconclusive and counts as
## rejected.
##
## Each score is a seed's score a game. With n seeds of mean m and squared deviations S, the
## log-likelihood ratio of "the mean is high" against "the mean is low" is
##   n (high - low) (2m - low - high) / (2v),  where v = (S + 10 * 0.25) / (n + 10),
## ten imagined seeds of variance 0.25 keeping v above nothing while every seed scores alike.
## The test accepts at ln(0.95 / 0.05) = 2.944 and rejects at -2.944.


func test_a_challenger_that_never_plays_differently_is_rejected_after_60_seeds() -> void:
	# Gain: low 0, high 0.06. Every seed 0: the ratio is -0.0036 n (n + 10) / 5, which is
	# -2.931 at 59 seeds and -3.024 at 60.
	var sequential: SequentialTest = SequentialTest.of_gain()

	_add(sequential, 0.0, 59)
	var after_59: SequentialTest.Verdict = sequential.verdict
	_add(sequential, 0.0, 1)

	assert_eq(after_59, SequentialTest.Verdict.UNDECIDED)
	assert_eq(sequential.verdict, SequentialTest.Verdict.REJECTED)
	assert_eq(sequential.count, 60)
	assert_false(sequential.is_accepted())


func test_a_challenger_that_wins_every_seed_by_half_a_game_is_accepted_after_12() -> void:
	# Every seed 0.5: the ratio is 0.06 * 0.94 n (n + 10) / 5, which is 2.606 at 11 seeds and
	# 2.978 at 12.
	var sequential: SequentialTest = SequentialTest.of_gain()

	_add(sequential, 0.5, 11)
	var after_11: SequentialTest.Verdict = sequential.verdict
	_add(sequential, 0.5, 1)

	assert_eq(after_11, SequentialTest.Verdict.UNDECIDED)
	assert_eq(sequential.verdict, SequentialTest.Verdict.ACCEPTED)
	assert_eq(sequential.count, 12)
	assert_true(sequential.is_accepted())


func test_a_no_loss_test_accepts_a_change_that_never_plays_differently_after_60_seeds() -> void:
	# No loss: low -0.06, high 0. Every seed 0: the ratio is 0.0036 n (n + 10) / 5.
	var sequential: SequentialTest = SequentialTest.of_no_loss()

	_add(sequential, 0.0, 59)
	var after_59: SequentialTest.Verdict = sequential.verdict
	_add(sequential, 0.0, 1)

	assert_eq(after_59, SequentialTest.Verdict.UNDECIDED)
	assert_eq(sequential.verdict, SequentialTest.Verdict.ACCEPTED)


func test_a_no_loss_test_rejects_a_change_that_loses_every_seed_by_half_a_game() -> void:
	# Every seed -0.5: the ratio is -0.06 * 0.94 n (n + 10) / 5, past -2.944 at 12 seeds.
	var sequential: SequentialTest = SequentialTest.of_no_loss()

	_add(sequential, -0.5, 12)

	assert_eq(sequential.verdict, SequentialTest.Verdict.REJECTED)
	assert_eq(sequential.count, 12)


func test_seeds_balanced_on_the_midpoint_stay_undecided_until_4000_and_count_as_rejected() -> void:
	# 1.03 and -0.97 in turn: after each pair the mean is 0.03, halfway from low to high, so the
	# ratio is 0; after each odd seed it is about 0.06. It never reaches either bound.
	var sequential: SequentialTest = SequentialTest.of_gain()

	for index: int in 1999:
		sequential.add(1.03)
		sequential.add(-0.97)
	sequential.add(1.03)
	var after_3999: SequentialTest.Verdict = sequential.verdict
	sequential.add(-0.97)
	sequential.add(1.03)

	assert_eq(after_3999, SequentialTest.Verdict.UNDECIDED)
	assert_eq(sequential.verdict, SequentialTest.Verdict.INCONCLUSIVE)
	assert_eq(sequential.count, 4000, "Nothing is added once it is decided.")
	assert_false(sequential.is_accepted())


func _add(sequential: SequentialTest, score: float, times: int) -> void:
	for index: int in times:
		sequential.add(score)
