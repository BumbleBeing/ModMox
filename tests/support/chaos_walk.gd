extends RefCounted
## Walks for milestone 27's tests of the Chaos Node: a debug run whose map has a Chaos Node the
## Hero can reach, walked onto it on a Path that leads there, each encounter on the way counted
## as won, with the Dilemmas a Chaos Node draws from given by the test.

## The Run Seed a_run_with_chaos() found from each first seed tried, so that it looks once.
static var _found: Dictionary[int, int] = {}


## A debug run of the first Run Seed from [param from] whose map has a Chaos Node the Hero can
## reach from its Start Node, drawing from [param dilemmas] alone.
static func a_run_with_chaos(dilemmas: Array[Dilemma], from: int = 1) -> Run:
	var run: Run = null
	if _found.has(from):
		run = Run.debug(_found[from])
	else:
		for run_seed: int in range(from, from + 200):
			run = Run.debug(run_seed)
			if run.stage_visit.map.leads_to(run.stage_visit.current, StageMap.Kind.CHAOS):
				_found[from] = run_seed
				break
	run.dilemmas = dilemmas
	return run


## A debug run walked onto its first Chaos Node, drawing from [param dilemmas] alone.
static func at_chaos(dilemmas: Array[Dilemma], from: int = 1) -> Run:
	var run: Run = a_run_with_chaos(dilemmas, from)
	to_the_chaos(run)
	return run


## Walks [param run] onto the next Chaos Node it can reach, each encounter on the way won.
static func to_the_chaos(run: Run) -> void:
	var visit: StageVisit = run.stage_visit
	for step: int in 60:
		if visit.must_play():
			run.record_encounter(true)
			continue
		if visit.must_take():
			run.take_from_trove(0)
			continue
		var choices: Array[int] = visit.choices()
		var next: int = -1
		for id: int in choices:
			if visit.map.nodes[id].kind == StageMap.Kind.CHAOS:
				run.move_to(id)
				return
			if next == -1 and visit.map.leads_to(id, StageMap.Kind.CHAOS):
				next = id
		if next == -1:
			return
		run.move_to(next)

