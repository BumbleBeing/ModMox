class_name Calibration
extends RefCounted
## A search for the AI Profile's defaults (glossary "Calibration", ADR 0123).
##
## It keeps a Calibration Pool, which begins with the defaults, and the pool's Nash Mixture.
## Whether to play aggressively, a yes or no, is tried first as a challenger of its own. Every
## other challenger comes from SPSA. Each step nudges every tuned weight at once, each up or down
## at random, plays the set nudged up against the set nudged down, and moves every weight toward
## the side that won; the set a stretch of steps reaches is a challenger. A challenger joins the
## pool only if it shows a gain against the Nash Mixture, its opponent in each seed drawn from
## the mixture by its chances. A member that joins then plays every member it has not yet met
## often enough, and the mixture is solved again. Once [member failures_to_stop] challengers in
## a row fail to join, the member that does best against the mixture plays the defaults on seeds
## the search never used: at Easy on cross-deck pairings it must show a gain, and at Normal no
## loss. It is offered only if it passes both.
##
## It is a sequence of Tournaments: [method next_tournament] gives the next one, and
## [method take] takes it in once it is decided. Everything it holds follows from their results
## alone, so one stopped part way is taken up again by giving a fresh one, with the same
## options, the same results in the same order.

enum Stage { CHALLENGE, FILL, STEP, FINAL_EASY, FINAL_NORMAL, OVER }

## The member of the pool that is the AI Profile's defaults.
const DEFAULTS: int = 0
## The yes-or-no setting tried as a challenger of its own.
const AGGRESSION: String = "plays_aggressively"
## The final checks begin this far past the search's first seed, so the search never uses theirs.
const FINAL_SEED_OFFSET: int = 10000000
## SPSA's learning rate after k steps is the first one over (1 + k / DECAY_STEPS) to the power
## DECAY_POWER, Spall's usual schedule, so it settles as steps go by.
const DECAY_STEPS: float = 100.0
const DECAY_POWER: float = 0.602
## Each weight is nudged by this share of its range, and by at least 1.
const NUDGE_SHARE: float = 1.0 / 16.0
## The keyword settings, with the abilities they weigh. A keyword no deck has cannot be
## measured, so its settings are not tuned.
const KEYWORD_SETTINGS: Dictionary[String, Array] = {
	"flying_bonus_per_damage": ["FlyingAbility"],
	"deathtouch_bonus": ["DeathtouchAbility"],
	"lifelink_bonus": ["LifelinkAbility"],
	"lifelink_bonus_per_damage": ["LifelinkAbility"],
	"double_strike_bonus": ["DoubleStrikeAbility"],
	"double_strike_bonus_per_damage": ["DoubleStrikeAbility"],
	"first_strike_bonus": ["FirstStrikeAbility"],
	"first_strike_bonus_per_damage": ["FirstStrikeAbility"],
	"vigilance_bonus_per_damage_and_toughness": ["VigilanceAbility"],
	"trample_bonus_per_damage_over_one": ["TrampleAbility"],
	"evasion_bonus_per_damage": ["MenaceAbility", "SkulkAbility", "CantBeBlockedByAbility",
		"CantBeBlockedByMoreThanOneAbility"],
	"unblockable_bonus_per_damage": ["CantBeBlockedAbility"],
	"indestructible_bonus": ["IndestructibleAbility"],
	"protection_bonus": ["ProtectionAbility", "ProtectionFromChosenColorContinuousEffect"],
	"defender_cost": ["DefenderAbility", "CantAttackAbility"],
	"defender_cost_per_damage": ["DefenderAbility", "CantAttackAbility"],
	"cant_block_cost_per_toughness": ["CantBlockAbility"],
	"can_block_only_cost_per_toughness": ["CanBlockOnlyAbility"],
	"activated_ability_bonus": ["ActivatedAbility"],
}

# --- Its options, fixed when it begins and kept with it ----------------------------------

## The decks it plays, by their file names in content/decks/.
var decks: Array[String] = []
var first_seed: int = 1
## The settings SPSA tunes, in name order.
var tuned: Array[String] = []
## How many SPSA steps make a challenger, and how many Seed Pairs a step plays.
var stretch_steps: int = 20
var seed_pairs_a_step: int = 5
## It stops searching once this many challengers in a row fail to join the pool.
var failures_to_stop: int = 10
## Two members play at least this many Seed Pairs before their score goes into the table.
var table_seed_pairs: int = 100
## How far a step moves each weight, in nudges, for each point a Seed Pair scores: Spall's a/c.
var learning_rate: float = 0.2

# --- What it has found --------------------------------------------------------------------

## The Calibration Pool, the defaults first.
var pool: Array[Contender] = []
## The chance of each member in the pool's Nash Mixture.
var mixture: PackedFloat64Array = PackedFloat64Array([1.0])
## Where SPSA has reached, by tuned setting: not yet whole numbers.
var theta: Dictionary[String, float] = {}
var stage: Stage = Stage.CHALLENGE
var steps_taken: int = 0
var failures_in_a_row: int = 0
## The member it offers once both final checks pass, or null.
var offered: Contender = null

var _ranges: Dictionary[String, Vector2i] = {}
var _defaults: AiProfile = AiProfile.new()
## Each pair of members' scores: the sum of the first's over the Seed Pairs they played, and how
## many they played.
var _sums: Array[PackedFloat64Array] = [PackedFloat64Array([0.0])]
var _counts: Array[PackedInt32Array] = [PackedInt32Array([0])]
var _challenger: Contender = null
var _challengers: int = 0
var _challenger_lines: Array[String] = []
var _final_lines: Array[String] = []
## The members the newest has still to play enough of.
var _fill: Array[int] = []
## The member the final checks are for.
var _finalist: int = DEFAULTS
var _taken: int = 0
var _next_seed: int = 1
var _final_seed: int = 1


func _init(calibration_decks: Array[String], first: int, tuned_settings: Array[String]) -> void:
	decks = calibration_decks
	first_seed = first
	_next_seed = first
	_final_seed = first + FINAL_SEED_OFFSET
	_ranges = AiProfile.calibrated_ranges()
	tuned = tuned_settings.filter(func(setting: String) -> bool: return _ranges.has(setting))
	tuned.sort()
	for setting: String in tuned:
		theta[setting] = float(_default_of(setting))
	pool.append(Contender.new("the defaults", "easy"))
	_challenger = _new_challenger({AGGRESSION: 1 - _default_of(AGGRESSION)})


## The settings a Calibration on [param deck_names] tunes: every setting that declares a range,
## less the keyword settings whose keywords none of the decks has.
static func tuned_for(deck_names: Array[String]) -> Array[String]:
	var found: Dictionary[String, bool] = classes_in(deck_names)
	var settings: Array[String] = []
	for setting: String in AiProfile.calibrated_ranges():
		var kinds: Array = KEYWORD_SETTINGS.get(setting, [])
		if kinds.is_empty() or kinds.any(func(kind: Variant) -> bool: return found.has(str(kind))):
			settings.append(setting)
	settings.sort()
	return settings


## The name of every class, and every class it extends, that anything in [param deck_names] is
## made of: its cards, their abilities, the tokens they make, and so on down.
static func classes_in(deck_names: Array[String]) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	var visited: Dictionary[int, bool] = {}
	for deck_name: String in deck_names:
		_collect_classes(load(Tournament.DECKS_FOLDER + "%s.tres" % deck_name), found, visited)
	return found


# --- The sequence of Tournaments ------------------------------------------------------------

## The Tournament to play next, or null once it is over.
func next_tournament() -> Tournament:
	match stage:
		Stage.CHALLENGE:
			var nash: Contender = Contender.new("the Nash Mixture", "easy")
			var tournament: Tournament = _tournament(_challenger, nash, Tournament.Pairing.MIRROR,
				Tournament.Claim.GAIN, _next_seed)
			tournament.opponents = pool.duplicate()
			tournament.chances = mixture.duplicate()
			return tournament
		Stage.FILL:
			var newest: int = pool.size() - 1
			var meeting: Tournament = _tournament(pool[newest], pool[_fill[0]], Tournament.Pairing.MIRROR,
				Tournament.Claim.GAIN, _next_seed)
			meeting.fixed_seeds = table_seed_pairs - _counts[newest][_fill[0]]
			return meeting
		Stage.STEP:
			var nudges: PackedInt32Array = _nudges(steps_taken)
			var step: Tournament = _tournament(_nudged(1, nudges, "step %d nudged up" % (steps_taken + 1)),
				_nudged(-1, nudges, "step %d nudged down" % (steps_taken + 1)), Tournament.Pairing.MIRROR,
				Tournament.Claim.GAIN, _next_seed)
			step.fixed_seeds = seed_pairs_a_step
			return step
		Stage.FINAL_EASY:
			return _tournament(pool[_finalist], pool[DEFAULTS], Tournament.Pairing.CROSS_DECK,
				Tournament.Claim.GAIN, _final_seed)
		Stage.FINAL_NORMAL:
			return _tournament(Contender.new(pool[_finalist].title, "normal", pool[_finalist].settings),
				Contender.new(pool[DEFAULTS].title, "normal"), Tournament.Pairing.MIRROR, Tournament.Claim.NO_LOSS,
				_final_seed)
	return null


## The name of [method next_tournament]'s Tournament, for its folder: its place in the sequence
## and what it is.
func tournament_name() -> String:
	var what: String = ""
	match stage:
		Stage.CHALLENGE:
			what = "challenger_%d" % _challengers
		Stage.FILL:
			what = "meeting_%d_%d" % [pool.size() - 1, _fill[0]]
		Stage.STEP:
			what = "step_%d" % (steps_taken + 1)
		Stage.FINAL_EASY:
			what = "final_easy"
		Stage.FINAL_NORMAL:
			what = "final_normal"
		Stage.OVER:
			what = "over"
	return "%03d_%s" % [_taken + 1, what]


## Takes in [param tournament], the one [method next_tournament] gave, once it is decided.
func take(tournament: Tournament) -> void:
	_taken += 1
	match stage:
		Stage.CHALLENGE:
			_next_seed = tournament.next_seed()
			_take_challenge(tournament)
		Stage.FILL:
			_next_seed = tournament.next_seed()
			var newest: int = pool.size() - 1
			for result: SeedResult in _clean(tournament.counted):
				_add(newest, _fill[0], result.score())
			_fill.pop_front()
			if _fill.is_empty():
				mixture = NashMixture.of(table())
				stage = _after_challenge()
		Stage.STEP:
			_next_seed = tournament.next_seed()
			_take_step(tournament)
		Stage.FINAL_EASY:
			_final_seed = tournament.next_seed()
			_final_lines.append(tournament.summary())
			stage = Stage.FINAL_NORMAL if tournament.is_claim_shown() else Stage.OVER
		Stage.FINAL_NORMAL:
			_final_lines.append(tournament.summary())
			if tournament.is_claim_shown():
				offered = pool[_finalist]
			stage = Stage.OVER


func is_over() -> bool:
	return stage == Stage.OVER


## Each pair of members' score a game, the first's against the second's: the table the Nash
## Mixture is solved from.
func table() -> Array[PackedFloat64Array]:
	var scores: Array[PackedFloat64Array] = []
	for member: int in pool.size():
		var row: PackedFloat64Array = PackedFloat64Array()
		for opponent: int in pool.size():
			var count: int = _counts[member][opponent]
			row.append(0.0 if count == 0 else _sums[member][opponent] / count)
		scores.append(row)
	return scores


## The member that does best against the Nash Mixture.
func leader() -> int:
	return NashMixture.best_against(table(), mixture)


## What [param contender] sets [param setting] to, or the AI Profile's default.
func value_of(contender: Contender, setting: String) -> int:
	return contender.settings.get(setting, _default_of(setting))


## The AI Profile a Calibration offers, saved with only the values that differ from the
## defaults; null if it offers nothing.
func candidate_profile() -> AiProfile:
	return null if offered == null else offered.profile()


## Its options, to be kept beside its Tournaments so it can be taken up again.
func to_options() -> Dictionary:
	return {"decks": decks, "first_seed": first_seed, "tuned": tuned, "stretch_steps": stretch_steps,
		"seed_pairs_a_step": seed_pairs_a_step, "failures_to_stop": failures_to_stop,
		"table_seed_pairs": table_seed_pairs, "learning_rate": learning_rate}


## A Calibration begun with [param options] as [method to_options] wrote them, read back from
## JSON. Its values are open, since JSON keeps every number as a float.
static func from_options(options: Dictionary) -> Calibration:
	var read_decks: Array[String] = []
	for deck: Variant in options.get("decks", []):
		read_decks.append(str(deck))
	var read_tuned: Array[String] = []
	for setting: Variant in options.get("tuned", []):
		read_tuned.append(str(setting))
	var calibration: Calibration = Calibration.new(read_decks, int(options.get("first_seed", 1)), read_tuned)
	calibration.stretch_steps = int(options.get("stretch_steps", calibration.stretch_steps))
	calibration.seed_pairs_a_step = int(options.get("seed_pairs_a_step", calibration.seed_pairs_a_step))
	calibration.failures_to_stop = int(options.get("failures_to_stop", calibration.failures_to_stop))
	calibration.table_seed_pairs = int(options.get("table_seed_pairs", calibration.table_seed_pairs))
	calibration.learning_rate = float(options.get("learning_rate", calibration.learning_rate))
	return calibration


## What it has found so far, for the user to accept or not.
func report() -> String:
	var lines: Array[String] = [
		"Calibration at Easy on %d decks (%s), from seed %d." % [decks.size(), ", ".join(decks), first_seed],
		"SPSA: stretches of %d steps of %d Seed Pairs, learning rate %.3f; it stops once %d challengers in a row fail to join." % [
			stretch_steps, seed_pairs_a_step, learning_rate, failures_to_stop],
		"Tuned: %s." % ", ".join(tuned)]
	var kept: Array[String] = []
	for setting: String in _ranges:
		if not tuned.has(setting):
			kept.append(setting)
	kept.sort()
	if not kept.is_empty():
		lines.append("Kept, since no deck has their keyword: %s." % ", ".join(kept))
	lines.append("")
	lines.append("%d SPSA steps taken. Challengers:" % steps_taken)
	lines.append_array(_challenger_lines)
	lines.append("")
	lines.append("The pool and its Nash Mixture:")
	var scores: Array[PackedFloat64Array] = table()
	for member: int in pool.size():
		if member >= mixture.size():
			lines.append("  %s: still meeting the pool%s" % [pool[member].title, _differences(pool[member])])
			continue
		lines.append("  %s: %.1f%% of the mixture, scoring %+.3f a game against it%s" % [pool[member].title,
			100.0 * mixture[member], NashMixture.score_against(scores, member, mixture), _differences(pool[member])])
	if not _final_lines.is_empty():
		lines.append("")
		lines.append("Final checks, against the defaults on fresh seeds:")
		for line: String in _final_lines:
			lines.append("  " + line)
	lines.append("")
	if offered != null:
		lines.append("Offered: %s. How far each weight moved:" % offered.title)
		for setting: String in tuned + [AGGRESSION] as Array[String]:
			var value: int = value_of(offered, setting)
			if value != _default_of(setting):
				lines.append("  %s: %d to %d" % [setting, _default_of(setting), value])
	elif is_over():
		lines.append("Nothing is offered.")
	else:
		lines.append("Still searching: %s next." % tournament_name())
	return "\n".join(lines)


# --- Taking Tournaments in --------------------------------------------------------------------

func _take_challenge(tournament: Tournament) -> void:
	var joins: bool = tournament.is_claim_shown()
	_challenger_lines.append("  %s%s: %s%s" % [_challenger.title, _differences(_challenger), tournament.summary(),
		"; it joins the pool" if joins else ""])
	if not joins:
		failures_in_a_row += 1
		stage = _after_challenge()
		return
	failures_in_a_row = 0
	pool.append(_challenger)
	for row: int in _sums.size():
		_sums[row].append(0.0)
		_counts[row].append(0)
	var new_sums: PackedFloat64Array = PackedFloat64Array()
	var new_counts: PackedInt32Array = PackedInt32Array()
	new_sums.resize(pool.size())
	new_counts.resize(pool.size())
	_sums.append(new_sums)
	_counts.append(new_counts)
	var newest: int = pool.size() - 1
	for result: SeedResult in _clean(tournament.counted):
		_add(newest, result.opponent, result.score())
	_fill.clear()
	for member: int in newest:
		if _counts[newest][member] < table_seed_pairs:
			_fill.append(member)
	if _fill.is_empty():
		mixture = NashMixture.of(table())
		stage = _after_challenge()
	else:
		stage = Stage.FILL


func _take_step(tournament: Tournament) -> void:
	var nudges: PackedInt32Array = _nudges(steps_taken)
	var won: float = 0.0
	for result: SeedResult in _clean(tournament.counted):
		won += result.score()
	var rate: float = learning_rate / pow(1.0 + steps_taken / DECAY_STEPS, DECAY_POWER)
	for index: int in tuned.size():
		var setting: String = tuned[index]
		var bounds: Vector2i = _ranges[setting]
		theta[setting] = clampf(theta[setting] + rate * won * nudges[index] * _nudge(setting), bounds.x, bounds.y)
	steps_taken += 1
	if steps_taken % stretch_steps == 0:
		var settings: Dictionary[String, int] = {}
		for setting: String in tuned:
			settings[setting] = _whole(setting, theta[setting])
		settings[AGGRESSION] = value_of(pool[leader()], AGGRESSION)
		_challenger = _new_challenger(settings)
		stage = Stage.CHALLENGE


## What follows a challenge or a meeting: another stretch of steps, or once enough challengers
## in a row have failed, the final checks, if a member other than the defaults leads.
func _after_challenge() -> Stage:
	if failures_in_a_row < failures_to_stop:
		return Stage.STEP
	_finalist = leader()
	if _finalist == DEFAULTS:
		_final_lines.append("The defaults do best against the Nash Mixture, so there is nothing to check.")
		return Stage.OVER
	return Stage.FINAL_EASY


# --- Helpers ----------------------------------------------------------------------------------

func _tournament(first: Contender, second: Contender, pairing: Tournament.Pairing, claim: Tournament.Claim,
		from_seed: int) -> Tournament:
	var contenders: Array[Contender] = [first, second]
	return Tournament.new(contenders, pairing, claim, decks, from_seed)


func _new_challenger(settings: Dictionary[String, int]) -> Contender:
	_challengers += 1
	return Contender.new("challenger %d" % _challengers, "easy", settings)


## Step [param step]'s nudge of each tuned setting, 1 or -1, from the step and the first seed
## alone, so a Calibration taken up again nudges as it did.
func _nudges(step: int) -> PackedInt32Array:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = ("%d:%d" % [first_seed, step]).hash()
	var nudges: PackedInt32Array = PackedInt32Array()
	for _setting: String in tuned:
		nudges.append(1 if rng.randi_range(0, 1) == 1 else -1)
	return nudges


## The contender [param direction] (1 or -1) times [param nudges] away from [member theta], with
## the leader's yes or no for playing aggressively.
func _nudged(direction: int, nudges: PackedInt32Array, title: String) -> Contender:
	var settings: Dictionary[String, int] = {}
	for index: int in tuned.size():
		var setting: String = tuned[index]
		settings[setting] = _whole(setting, theta[setting] + direction * nudges[index] * _nudge(setting))
	settings[AGGRESSION] = value_of(pool[leader()], AGGRESSION)
	return Contender.new(title, "easy", settings)


## How far a step nudges [param setting].
func _nudge(setting: String) -> float:
	var bounds: Vector2i = _ranges[setting]
	return maxf(1.0, roundf((bounds.y - bounds.x) * NUDGE_SHARE))


## [param value] as a whole number within [param setting]'s range.
func _whole(setting: String, value: float) -> int:
	return clampi(roundi(value), _ranges[setting].x, _ranges[setting].y)


func _default_of(setting: String) -> int:
	return int(_defaults.get(setting))


func _add(member: int, opponent: int, score: float) -> void:
	_sums[member][opponent] += score
	_sums[opponent][member] -= score
	_counts[member][opponent] += 1
	_counts[opponent][member] += 1


## The results among [param results] that ended cleanly.
static func _clean(results: Array[SeedResult]) -> Array[SeedResult]:
	return results.filter(func(result: SeedResult) -> bool: return result.failures.is_empty())


## ", setting a to b, ..." for each setting [param contender] has that differs from the defaults.
func _differences(contender: Contender) -> String:
	var changes: Array[String] = []
	for setting: String in tuned + [AGGRESSION] as Array[String]:
		var value: int = value_of(contender, setting)
		if value != _default_of(setting):
			changes.append("%s %d" % [setting, value])
	return "" if changes.is_empty() else " (%s)" % ", ".join(changes)


static func _collect_classes(value: Variant, found: Dictionary[String, bool], visited: Dictionary[int, bool]) -> void:
	if value is Array:
		for item: Variant in value:
			_collect_classes(item, found, visited)
		return
	if value is Dictionary:
		for key: Variant in value:
			_collect_classes(key, found, visited)
			_collect_classes(value[key], found, visited)
		return
	if not value is Object or value == null:
		return
	var object: Object = value
	if visited.has(object.get_instance_id()):
		return
	visited[object.get_instance_id()] = true
	var script: Script = object.get_script()
	while script != null:
		if script.get_global_name() != "":
			found[script.get_global_name()] = true
		script = script.get_base_script()
	for property: Dictionary in object.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_collect_classes(object.get(property["name"]), found, visited)
