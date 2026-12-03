extends RefCounted
## Walks for milestone 26's tests of the Trove: a debug run whose map has a Trove the Hero can
## reach, walked toward it on a Path that leads there, each encounter on the way counted as
## won, and the Elite Encounter before the Trove won or lost.

const BIG_GULP: String = "res://content/potions/big_gulp.tres"
const VIOLENT: String = "res://content/mods/violent.tres"
const SEERS_CUIRASS: String = "res://content/armor/seers_cuirass.tres"
const LIONSGUARD_HELM: String = "res://content/armor/lionsguard_helm.tres"

## The Run Seed a_run_with_a_trove() found from each first seed tried, so that it looks once.
static var _found: Dictionary[int, int] = {}


## A debug run of the first Run Seed from [param from] whose map has a Trove the Hero can
## reach from its Start Node, or null if none of the next two hundred has one.
static func a_run_with_a_trove(from: int = 1) -> Run:
	if _found.has(from):
		return Run.debug(_found[from])
	for run_seed: int in range(from, from + 200):
		var run: Run = Run.debug(run_seed)
		if run.stage_visit.map.leads_to(run.stage_visit.current, StageMap.Kind.TROVE):
			_found[from] = run_seed
			return run
	return null


## Walks [param run] to the Elite Encounter before a Trove and plays it, won when [param won]:
## the Hero stands on it, its Trove ahead. Every encounter before it is counted as won.
static func to_its_elite(run: Run, won: bool = true) -> void:
	_walk(run, won, true)


## Walks [param run] onto a Trove, through its Elite Encounter, won when [param won].
static func to_the_trove(run: Run, won: bool = true) -> void:
	_walk(run, won, false)


## The Trove ahead of the Elite Encounter [param run]'s Hero stands on, played or not, or -1.
static func trove_ahead(run: Run) -> int:
	for id: int in run.stage_visit.node().forward:
		if run.stage_visit.map.nodes[id].kind == StageMap.Kind.TROVE:
			return id
	return -1


## Three Items from Content, one of each kind, in place of what the Trove [param run]'s Hero
## stands on offers: Seer's Cuirass, Violent and Big Gulp, in that order.
static func offer_one_of_each(run: Run) -> void:
	var items: Array[Resource] = [load(SEERS_CUIRASS), load(VIOLENT), load(BIG_GULP)]
	run.stage_visit.trove = TroveOffer.holding(items)


static func _walk(run: Run, won: bool, stops_at_its_elite: bool) -> void:
	var visit: StageVisit = run.stage_visit
	for step: int in 60:
		if visit.node().kind == StageMap.Kind.TROVE:
			return
		if visit.must_play():
			var is_its_elite: bool = visit.node().kind == StageMap.Kind.ELITE \
					and trove_ahead(run) != -1
			run.record_encounter(won or not is_its_elite)
			if is_its_elite and stops_at_its_elite:
				return
			continue
		if visit.must_answer():
			run.answer_in_passing()
			continue
		var choices: Array[int] = visit.choices()
		var next: int = choices[0]
		for id: int in choices:
			if visit.map.leads_to(id, StageMap.Kind.TROVE):
				next = id
				break
		run.move_to(next)
