extends GutTest
## A Tournament (ADR 0123): H1, a Seed Pair between identical contenders in a Mirror Tournament
## scores exactly nothing; H5, a Tournament comes out the same whether its seeds are played by
## one worker or five, whose results arrive out of order.


func test_identical_contenders_split_a_mirror_seed_pair_exactly() -> void:
	var tournament: Tournament = _tournament(Tournament.Pairing.MIRROR)

	var result: SeedResult = TournamentSeed.play(tournament, 1)

	assert_eq(result.failures, [] as Array[String])
	assert_eq(result.winners.size(), 2, "A mirror seed is one Seed Pair.")
	assert_ne(result.winners[0], result.winners[1], "Each contender won from the same seat once.")
	assert_eq(result.game_turns[0], result.game_turns[1])
	assert_eq(result.score(), 0.0)


func test_results_arriving_out_of_order_from_five_workers_give_the_same_verdict_as_one() -> void:
	var one_worker: Tournament = _tournament(Tournament.Pairing.MIRROR)
	var five_workers: Tournament = _tournament(Tournament.Pairing.MIRROR)
	var seeds: Array[int] = []
	for encounter_seed: int in range(1, 41):
		seeds.append(encounter_seed)

	for encounter_seed: int in seeds:
		one_worker.record(_made_up_result(encounter_seed))
	for encounter_seed: int in _arrival_from_five_workers(seeds):
		five_workers.record(_made_up_result(encounter_seed))

	assert_true(one_worker.is_decided(), "The made-up seeds decide it well before seed 40.")
	assert_eq(five_workers.sequential_test.verdict, one_worker.sequential_test.verdict)
	assert_eq(five_workers.sequential_test.count, one_worker.sequential_test.count)
	assert_lt(one_worker.sequential_test.count, 40, "Seeds after the verdict are not counted.")
	assert_eq(five_workers.report(), one_worker.report())


func _tournament(pairing: Tournament.Pairing) -> Tournament:
	var contenders: Array[Contender] = [Contender.new("easy A", "easy"), Contender.new("easy B", "easy")]
	return Tournament.new(contenders, pairing, Tournament.Claim.GAIN, Tournament.content_decks(), 1)


## Seed n's Seed Pair as if played: the first contender wins both on Game Turn 20, but on every
## third seed each wins once on Game Turn 24.
func _made_up_result(encounter_seed: int) -> SeedResult:
	var result: SeedResult = SeedResult.new(encounter_seed)
	if encounter_seed % 3 == 0:
		result.add_encounter("first as Hero", Tournament.FIRST, 24)
		result.add_encounter("first as Villain", Tournament.SECOND, 24)
	else:
		result.add_encounter("first as Hero", Tournament.FIRST, 20)
		result.add_encounter("first as Villain", Tournament.FIRST, 20)
	return result


## The order five workers finish [param seeds] in: worker w plays every fifth seed from the
## w-th, and takes w + 1 units of time over each.
func _arrival_from_five_workers(seeds: Array[int]) -> Array[int]:
	var finishes: Array = []
	for index: int in seeds.size():
		var worker: int = index % 5
		var finished_at: int = (index / 5 + 1) * (worker + 1)
		finishes.append([finished_at, worker, seeds[index]])
	finishes.sort()
	var order: Array[int] = []
	for finish: Array in finishes:
		order.append(finish[2] as int)
	return order
