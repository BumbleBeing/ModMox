extends GutTest
## A Calibration (ADR 0123): H6, one stopped and taken up again reaches the same pool, mixture
## and report as one never stopped; H7, it never moves a weight outside its range. Both play a
## made-up game in which the contender that values a land more wins more often, so SPSA pushes
## land_value against the top of its range.

const LAND: String = "land_value"


func test_a_calibration_stopped_and_taken_up_again_ends_as_one_never_stopped() -> void:
	var whole: Calibration = _calibration()
	assert_true(_run(whole, {}, -1))
	var stopped_in: Dictionary[Calibration.Stage, bool] = {}

	# In a challenge, a step, a challenger's first meeting, a later one, and a long challenge.
	for stop_after: int in [3, 72, 330, 445, 1000]:
		var files: Dictionary[String, Array] = {}
		var stopped: Calibration = _calibration()
		assert_false(_run(stopped, files, stop_after), "Stopped after %d seeds." % stop_after)
		stopped_in[stopped.stage] = true
		var options: Dictionary = JSON.parse_string(JSON.stringify(stopped.to_options()))  # As the runner keeps them.
		var taken_up: Calibration = Calibration.from_options(options)

		assert_true(_run(taken_up, files, -1))
		assert_eq(taken_up.report(), whole.report(), "Stopped after %d seeds." % stop_after)
		assert_eq(taken_up.mixture, whole.mixture)
		assert_eq(taken_up.pool.map(func(member: Contender) -> Dictionary: return member.settings),
			whole.pool.map(func(member: Contender) -> Dictionary: return member.settings))
	for stage: Calibration.Stage in [Calibration.Stage.STEP, Calibration.Stage.CHALLENGE, Calibration.Stage.FILL]:
		assert_true(stopped_in.has(stage), "Stopped once in %s." % Calibration.Stage.find_key(stage))
	assert_gt(whole.pool.size(), 2, "Challengers joined the pool.")
	assert_not_null(whole.offered, "It offered the member that values a land most.")


func test_a_calibration_never_moves_a_weight_outside_its_range() -> void:
	var calibration: Calibration = _calibration()
	var ranges: Dictionary[String, Vector2i] = AiProfile.calibrated_ranges()
	var checked: Array[int] = [0]
	var highest_land: Array[float] = [0.0]

	_run(calibration, {}, -1, func(tournament: Tournament) -> void:
		for contender: Contender in tournament.contenders + tournament.opponents:
			for setting: String in ranges:
				var value: int = calibration.value_of(contender, setting)
				assert_between(value, ranges[setting].x, ranges[setting].y, "%s: %s" % [contender.title, setting])
				checked[0] += 1
		for setting: String in calibration.theta:
			assert_between(calibration.theta[setting], float(ranges[setting].x), float(ranges[setting].y), setting)
		highest_land[0] = maxf(highest_land[0], calibration.theta[LAND]))

	assert_gt(checked[0], 1000)
	assert_eq(highest_land[0], float(ranges[LAND].y), "SPSA pushed it against the top of its range, and no further.")
	assert_eq(calibration.value_of(calibration.offered, LAND), ranges[LAND].y)


## A small Calibration over every setting that declares a range.
func _calibration() -> Calibration:
	var settings: Array[String] = []
	settings.assign(AiProfile.calibrated_ranges().keys())
	var calibration: Calibration = Calibration.new(Tournament.content_decks(), 1, settings)
	calibration.stretch_steps = 4
	calibration.failures_to_stop = 3
	calibration.table_seed_pairs = 20
	return calibration


## Plays [param calibration] on, giving each Tournament first the results [param files] keeps
## for it and then new ones, played in seed order and kept there, until it is over (true) or
## [param stop_after] new seeds have been played (false). [param check] sees each Tournament.
func _run(calibration: Calibration, files: Dictionary[String, Array], stop_after: int, check: Callable = Callable()) -> bool:
	var played: int = 0
	while not calibration.is_over():
		var tournament: Tournament = calibration.next_tournament()
		if check.is_valid():
			check.call(tournament)
		var results: Array = files.get_or_add(calibration.tournament_name(), [])
		for result: SeedResult in results:
			tournament.record(result)
		var encounter_seed: int = tournament.first_seed + results.size()
		while not tournament.is_decided():
			if played == stop_after:
				return false
			var result: SeedResult = _played(tournament, encounter_seed)
			results.append(result)
			tournament.record(result)
			encounter_seed += 1
			played += 1
		calibration.take(tournament)
	return true


## A seed as if played: contenders that value a land alike split each Seed Pair exactly, as
## identical contenders do; otherwise the one that values it more wins each encounter more often.
func _played(tournament: Tournament, encounter_seed: int) -> SeedResult:
	var result: SeedResult = SeedResult.new(encounter_seed)
	result.opponent = tournament.opponent_of(encounter_seed)
	var edge: int = _land(tournament.contenders[Tournament.FIRST]) - _land(tournament.second_of(encounter_seed))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = encounter_seed * 7919 + edge
	for _seed_pair: int in tournament.seed_pairs_a_seed():
		if edge == 0:
			result.add_encounter("first as Hero", Tournament.FIRST, 20)
			result.add_encounter("first as Villain", Tournament.SECOND, 20)
			continue
		for seat: String in ["Hero", "Villain"]:
			var first_wins: bool = rng.randf() < clampf(0.5 + 0.04 * edge, 0.05, 0.95)
			result.add_encounter("first as " + seat, Tournament.FIRST if first_wins else Tournament.SECOND, 20)
	return result


func _land(contender: Contender) -> int:
	return contender.settings.get(LAND, 8)
