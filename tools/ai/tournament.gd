class_name Tournament
extends RefCounted
## Two AI contenders playing Seed Pairs until a sequential test says whether the first plays
## better than the second, or a set limit is reached (glossary "Tournament", ADR 0123). The
## second may be a Nash Mixture, a member of it drawn for each seed by its chances; and a
## Calibration's search step plays a fixed number of seeds instead.
##
## Seeds are counted in order from [member first_seed], whatever order their results arrive
## in, so the verdict, the seeds it took and the report are the same however many workers
## play them. A seed's results that arrive after the verdict are left out.

## Which decks each seed puts the contenders on. MIRROR: one deck on both sides, the seeds
## cycling through the decks (glossary "Mirror Tournament"). CROSS_DECK: two decks, the seeds
## cycling through every pair of them, and each contender plays both, so a seed is two Seed
## Pairs.
enum Pairing { MIRROR, CROSS_DECK }
## What the first contender must show: a gain over the second, or no loss to it.
enum Claim { GAIN, NO_LOSS }

## Who won an encounter: the first contender, the second, or nobody, for a draw.
const FIRST: int = 0
const SECOND: int = 1
const NOBODY: int = -1
const DECKS_FOLDER: String = "res://content/decks/"

var contenders: Array[Contender] = []
var pairing: Pairing = Pairing.MIRROR
var claim: Claim = Claim.GAIN
## The decks it plays, by their file names in content/decks/.
var decks: Array[String] = []
var first_seed: int = 1
var sequential_test: SequentialTest
## The members the second contender is drawn from for each seed by [member chances], when the
## first plays a Nash Mixture; empty when the second contender plays every seed.
var opponents: Array[Contender] = []
var chances: PackedFloat64Array = PackedFloat64Array()
## When more than 0, it is decided once this many seeds are counted, whatever the sequential
## test says.
var fixed_seeds: int = 0
## The results counted, in seed order.
var counted: Array[SeedResult] = []
## A line for each encounter, counted so far, that did not end cleanly or replay exactly.
var failures: Array[String] = []
var _lines: Array[String] = []
## Results that arrived before an earlier seed's, by seed.
var _waiting: Dictionary[int, SeedResult] = {}
var _next_seed: int = 1


func _init(tournament_contenders: Array[Contender], tournament_pairing: Pairing, tournament_claim: Claim,
		deck_names: Array[String], first: int) -> void:
	contenders = tournament_contenders
	pairing = tournament_pairing
	claim = tournament_claim
	decks = deck_names
	first_seed = first
	_next_seed = first
	if claim == Claim.GAIN:
		sequential_test = SequentialTest.of_gain(seed_pairs_a_seed())
	else:
		sequential_test = SequentialTest.of_no_loss(seed_pairs_a_seed())


## Every deck in content/decks/, by file name, in name order: the decks a Calibration plays
## unless it is given others.
static func content_decks() -> Array[String]:
	var names: Array[String] = []
	for file: String in DirAccess.get_files_at(DECKS_FOLDER):
		if file.ends_with(".tres"):
			names.append(file.trim_suffix(".tres"))
	names.sort()
	return names


func seed_pairs_a_seed() -> int:
	return 1 if pairing == Pairing.MIRROR else 2


## The decks of each Seed Pair of [param encounter_seed]: the first contender's deck, then the
## second's.
func decks_of(encounter_seed: int) -> Array[PackedStringArray]:
	if pairing == Pairing.MIRROR:
		var deck: String = decks[encounter_seed % decks.size()]
		return [PackedStringArray([deck, deck])]
	var pairs: Array[PackedStringArray] = []
	for first_index: int in decks.size():
		for second_index: int in range(first_index + 1, decks.size()):
			pairs.append(PackedStringArray([decks[first_index], decks[second_index]]))
	var pair: PackedStringArray = pairs[encounter_seed % pairs.size()]
	return [pair, PackedStringArray([pair[1], pair[0]])]


## Which of [member opponents] plays second on [param encounter_seed], drawn by [member chances]
## from that seed alone, so every worker draws the same; or -1 when there are none.
func opponent_of(encounter_seed: int) -> int:
	if opponents.is_empty():
		return -1
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = encounter_seed
	var draw: float = rng.randf()
	var last: int = 0
	for index: int in chances.size():
		if chances[index] <= 0.0:
			continue
		last = index
		draw -= chances[index]
		if draw < 0.0:
			return index
	return last  # A draw that rounding left past the last chance.


## The contender that plays second on [param encounter_seed].
func second_of(encounter_seed: int) -> Contender:
	var opponent: int = opponent_of(encounter_seed)
	return contenders[SECOND] if opponent == -1 else opponents[opponent]


## The last seed a worker plays. A fixed number of seeds ends there; a sequential test is
## decided by its most seeds counted, so twice as many is a backstop for seeds that failed.
func last_seed() -> int:
	if fixed_seeds > 0:
		return first_seed + fixed_seeds - 1
	return first_seed + 2 * sequential_test.most_seeds


## Takes in one seed's [param result], counting it once every seed before it is counted.
func record(result: SeedResult) -> void:
	if is_decided() or result.encounter_seed < _next_seed:
		return
	_waiting[result.encounter_seed] = result
	while not is_decided() and _waiting.has(_next_seed):
		var next: SeedResult = _waiting[_next_seed]
		_waiting.erase(_next_seed)
		_count(next)
		_next_seed += 1
	if is_decided():
		_waiting.clear()


func is_decided() -> bool:
	if fixed_seeds > 0:
		return counted.size() >= fixed_seeds
	return sequential_test.verdict != SequentialTest.Verdict.UNDECIDED


## Whether the first contender showed what it had to.
func is_claim_shown() -> bool:
	return sequential_test.is_accepted()


## The first seed not yet counted.
func next_seed() -> int:
	return _next_seed


## A line for each encounter counted, the verdict, and any failures.
func report() -> String:
	return "\n".join(_lines + [summary()] + failures)


## The verdict in a line.
func summary() -> String:
	if fixed_seeds > 0:
		return "%s against %s, %s: %d seeds played; %s scores %+.3f a game" % [contenders[FIRST].title,
			contenders[SECOND].title, Pairing.find_key(pairing).to_lower(), counted.size(), contenders[FIRST].title,
			sequential_test.mean()]
	var shown: String = "a gain" if claim == Claim.GAIN else "no loss"
	var verdict: String = "undecided"
	match sequential_test.verdict:
		SequentialTest.Verdict.ACCEPTED:
			verdict = "%s shown" % shown
		SequentialTest.Verdict.REJECTED:
			verdict = "%s not shown" % shown
		SequentialTest.Verdict.INCONCLUSIVE:
			verdict = "inconclusive, so %s not shown" % shown
	return "%s against %s, %s, claiming %s: %s after %d seeds (%d Seed Pairs); %s scores %+.3f a game (ratio %.2f, bounds %.2f and %.2f)" % [
		contenders[FIRST].title, contenders[SECOND].title, Pairing.find_key(pairing).to_lower(), shown, verdict,
		sequential_test.count, sequential_test.count * seed_pairs_a_seed(), contenders[FIRST].title,
		sequential_test.mean(), sequential_test.log_likelihood_ratio(), SequentialTest.lower_bound(),
		SequentialTest.upper_bound()]


## Everything a worker needs to play its seeds, to be written as JSON.
func to_spec() -> Dictionary:
	return {"contenders": contenders.map(func(contender: Contender) -> Dictionary: return contender.to_dictionary()),
		"pairing": Pairing.find_key(pairing), "claim": Claim.find_key(claim), "decks": decks,
		"first_seed": first_seed, "fixed_seeds": fixed_seeds,
		"opponents": opponents.map(func(opponent: Contender) -> Dictionary: return opponent.to_dictionary()),
		"chances": Array(chances)}


## [method to_spec] as JSON, every number written in full, so a worker draws each seed's opponent
## from the very chances this process holds.
func spec_text() -> String:
	return JSON.stringify(to_spec(), "\t", true, true)


## [param spec] as [method to_spec] wrote it, read back from JSON. Its values are open, since
## JSON keeps every number as a float.
static func from_spec(spec: Dictionary) -> Tournament:
	var read_contenders: Array[Contender] = []
	for data: Variant in spec.get("contenders", []):
		read_contenders.append(Contender.from_dictionary(data as Dictionary))
	var read_decks: Array[String] = []
	for deck: Variant in spec.get("decks", []):
		read_decks.append(str(deck))
	var read_pairing: Pairing = Pairing.get(str(spec.get("pairing", "MIRROR")), Pairing.MIRROR) as Pairing
	var read_claim: Claim = Claim.get(str(spec.get("claim", "GAIN")), Claim.GAIN) as Claim
	var tournament: Tournament = Tournament.new(read_contenders, read_pairing, read_claim, read_decks,
		int(spec.get("first_seed", 1)))
	tournament.fixed_seeds = int(spec.get("fixed_seeds", 0))
	for data: Variant in spec.get("opponents", []):
		tournament.opponents.append(Contender.from_dictionary(data as Dictionary))
	for chance: Variant in spec.get("chances", []):
		tournament.chances.append(float(chance))
	return tournament


func _count(result: SeedResult) -> void:
	for index: int in result.winners.size():
		var winner: int = result.winners[index]
		var won: String = "nobody" if winner == NOBODY else contenders[winner].title
		_lines.append("%s: %s won on Game Turn %d" % [result.labels[index], won, result.game_turns[index]])
	counted.append(result)
	if not result.failures.is_empty():
		failures.append_array(result.failures)
		return
	sequential_test.add(result.score())
