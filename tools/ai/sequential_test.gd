class_name SequentialTest
extends RefCounted
## The sequential probability ratio test a Tournament decides by (ADR 0123). It is given each
## seed's score a game, in seed order, and decides between a low mean and a high one: "no gain"
## against "a gain of 0.06 a game" ([method of_gain]), or "a loss of 0.06 a game" against "no
## loss" ([method of_no_loss]), each error at 5%. The scores are taken as normal with the
## variance seen so far, as chess engine testing takes its game pairs, since a seed's Seed
## Pairs are scored together and most split.

enum Verdict { UNDECIDED, ACCEPTED, REJECTED, INCONCLUSIVE }

## The smallest gain worth keeping, a game: about 53 wins in 100 at even speed.
const MARGIN: float = 0.06
## The chance of accepting a mean that is low, and of rejecting one that is high.
const ERROR_RATE: float = 0.05
## A test still undecided at this many Seed Pairs is inconclusive, which counts as rejected.
const MOST_SEED_PAIRS: int = 4000
## Imagined seeds of [constant PRIOR_VARIANCE] that the variance is worked out with. Without
## them a challenger that has played alike for a seed or two would have no variance and be
## rejected at once; with them, one that never plays differently is rejected after 60 seeds,
## and the gain a single different Seed Pair could bring is not ruled out sooner.
const PRIOR_SEEDS: float = 10.0
const PRIOR_VARIANCE: float = 0.25

## The mean a game if the claim is false, and if it is true.
var low_mean: float = 0.0
var high_mean: float = MARGIN
## The most seeds it takes before it is inconclusive.
var most_seeds: int = MOST_SEED_PAIRS
var verdict: Verdict = Verdict.UNDECIDED
## Seeds added so far.
var count: int = 0
var _sum: float = 0.0
var _sum_of_squares: float = 0.0


func _init(low: float, high: float, seed_pairs_a_seed: int = 1) -> void:
	low_mean = low
	high_mean = high
	most_seeds = MOST_SEED_PAIRS / seed_pairs_a_seed


## A test that accepts a gain of [constant MARGIN] a game.
static func of_gain(seed_pairs_a_seed: int = 1) -> SequentialTest:
	return SequentialTest.new(0.0, MARGIN, seed_pairs_a_seed)


## A test that accepts no loss: at most [constant MARGIN] a game worse.
static func of_no_loss(seed_pairs_a_seed: int = 1) -> SequentialTest:
	return SequentialTest.new(-MARGIN, 0.0, seed_pairs_a_seed)


## Adds the next seed's [param score] a game, unless it is decided already.
func add(score: float) -> void:
	if verdict != Verdict.UNDECIDED:
		return
	count += 1
	_sum += score
	_sum_of_squares += score * score
	var ratio: float = log_likelihood_ratio()
	if ratio >= upper_bound():
		verdict = Verdict.ACCEPTED
	elif ratio <= lower_bound():
		verdict = Verdict.REJECTED
	elif count >= most_seeds:
		verdict = Verdict.INCONCLUSIVE


## Whether it accepted the claim. An inconclusive test did not.
func is_accepted() -> bool:
	return verdict == Verdict.ACCEPTED


## The mean score a game of the seeds added.
func mean() -> float:
	return 0.0 if count == 0 else _sum / count


## The log-likelihood ratio of the high mean against the low one, given the seeds added.
func log_likelihood_ratio() -> float:
	if count == 0:
		return 0.0
	var squares: float = maxf(_sum_of_squares - count * mean() * mean(), 0.0)
	var variance: float = (squares + PRIOR_SEEDS * PRIOR_VARIANCE) / (count + PRIOR_SEEDS)
	return count * (high_mean - low_mean) * (2.0 * mean() - low_mean - high_mean) / (2.0 * variance)


## The ratio at which the claim is accepted: ln((1 - beta) / alpha).
static func upper_bound() -> float:
	return log((1.0 - ERROR_RATE) / ERROR_RATE)


## The ratio at which it is rejected: ln(beta / (1 - alpha)).
static func lower_bound() -> float:
	return log(ERROR_RATE / (1.0 - ERROR_RATE))
