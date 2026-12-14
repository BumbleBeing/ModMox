class_name AiSimulation
extends RefCounted
## One-step simulation (A181) and rollouts (A190): play a choice out on a Simulation Copy
## with CHEAP Agents answering for both players, then score the result with the Board
## Evaluator.

## A copy that could not go on scores below any real outcome.
const FAILED: int = -2 * AiBoardEvaluator.WIN
## The most answers one play-out may give, so a runaway copy always stops.
const DECISION_CAP: int = 400
## A rollout plays the rest of the current Game Turn and then this many more (A190).
const ROLLOUT_EXTRA_TURNS: int = 1
## The most answers one rollout may give.
const ROLLOUT_DECISION_CAP: int = 1500

## How far one-step simulation plays a choice out before it is scored (play_out()). In
## combat each plays on until combat is over, so the damage counts, except TURN.
enum Horizon {
	## Until the stack is empty and the choosing player has priority again, or the step ends,
	## counted from once the choice is made: so passing, which ends the step, was scored
	## after the next step's turn-based actions, and a play before them.
	PRIORITY,
	## Until the step of the decision ends, the choosing player passing whenever it has
	## priority with nothing pending, as passing does, so a play and passing are scored at
	## the same moment (ADR 0020's addendum of 2026-12-06).
	STEP,
	## Until the Game Turn of the decision is over, so everything that lasts until end of
	## turn has worn off.
	TURN,
}


## Submits [param answer] on [param copy], [param repeats] times if it is a Repeat Plan,
## plays on to [param horizon], and returns [param player_id]'s score of the result. STEP
## and TURN are counted from the decision, before the answer is submitted, so a pass that
## ends the step or the Game Turn is played no further than any other answer (as a rollout's
## horizon is, A193).
static func score_answer(copy: MmEngine, answer: Variant, player_id: int, profile: AiProfile,
		repeats: int = 1, horizon: Horizon = Horizon.PRIORITY) -> int:
	var decided: MmGameState = copy.game_state()
	var game_turn: int = decided.game_turn
	var step: MmTurn.Step = decided.step
	if submit_plan(copy, answer, repeats, player_id, profile) == 0:
		return FAILED
	if horizon == Horizon.PRIORITY:
		play_out(copy, player_id, profile)
	else:
		_play_out_from(copy, player_id, profile, horizon, game_turn, step)
	if copy.has_failed():
		return FAILED
	return AiBoardEvaluator.score(copy.game_state(), player_id, profile)


## Submits [param answer] on [param copy]. With more than one of [param repeats] it is a
## Repeat Plan (glossary): the same ability is activated again, each time once the last
## activation has resolved and [param player_id] has priority, for as long as the engine
## still offers it in the same step. Returns how many times the answer was submitted; 0 if
## the first was rejected or rewound (_was_rewound()). [param player_id]'s targets go to
## [param favored_target_ids] first (AiAgent.favored_target_ids).
static func submit_plan(copy: MmEngine, answer: Variant, repeats: int, player_id: int, profile: AiProfile,
		favored_target_ids: Array[int] = []) -> int:
	var first: PriorityDecision = copy.pending_decision() as PriorityDecision
	var activate: ActivateAbilityAction = null
	if repeats > 1 and first != null and answer is int:
		activate = first.actions[answer as int] as ActivateAbilityAction
	var answered_before: int = copy.decision_count()
	if copy.submit(answer) != "" or _was_rewound(copy, answered_before, player_id, profile, favored_target_ids):
		return 0
	if activate == null:
		return 1
	var step: MmTurn.Step = copy.game_state().step
	var game_turn: int = copy.game_state().game_turn
	var made: int = 1
	while made < repeats:
		_play_until_resolved(copy, player_id, profile, activate, favored_target_ids)
		var state: MmGameState = copy.game_state()
		var pending: PriorityDecision = copy.pending_decision() as PriorityDecision
		if copy.has_failed() or copy.is_over() or pending == null or pending.player_id != player_id \
				or state.step != step or state.game_turn != game_turn:
			break
		var again: int = _index_of(pending, activate)
		if again == -1 or copy.submit(again) != "":
			break
		made += 1
	return made


## Plays [param copy] on with CHEAP Agents until none of [param activate]'s activations is
## left on the stack and [param player_id] has priority, or the step ends.
static func _play_until_resolved(copy: MmEngine, player_id: int, profile: AiProfile, activate: ActivateAbilityAction,
		favored_target_ids: Array[int] = []) -> void:
	var driver: MmEncounterDriver = _cheap_driver(copy, player_id, profile, DECISION_CAP, 0, favored_target_ids)
	var start: MmGameState = copy.game_state()
	var start_turn: int = start.game_turn
	var start_step: MmTurn.Step = start.step
	driver.run_until(func(running: MmEngine) -> bool:
		var state: MmGameState = running.game_state()
		if state.game_turn != start_turn or state.step != start_step:
			return true
		var pending: MmPendingDecision = running.pending_decision()
		if not (pending is PriorityDecision and pending.player_id == player_id):
			return false
		for item: MmGameObject in state.stack.objects():
			if item.ability != null and item.source_object_id == activate.object_id and item.controller_id == player_id:
				return false
		return true)


## Whether the answer just submitted on [param copy], after [param answered_before] answers,
## began a cast or activation that could not be paid for, which the engine rewinds as if it
## never began (CR 728, ADR 0015), so that the same decision is pending again. CHEAP Agents
## pay for it first. Such an answer changes nothing, and given in the real game it would be
## rewound there too and asked again, so it is no answer at all.
static func _was_rewound(copy: MmEngine, answered_before: int, player_id: int, profile: AiProfile,
		favored_target_ids: Array[int] = []) -> bool:
	if copy.is_casting():
		_cheap_driver(copy, player_id, profile, DECISION_CAP, 0, favored_target_ids).run_until(func(running: MmEngine) -> bool:
			return not running.is_casting())
	return copy.decision_count() <= answered_before


static func _index_of(decision: PriorityDecision, activate: ActivateAbilityAction) -> int:
	for index: int in decision.actions.size():
		var other: ActivateAbilityAction = decision.actions[index] as ActivateAbilityAction
		if other != null and other.object_id == activate.object_id and other.ability_index == activate.ability_index \
				and other.mana_type == activate.mana_type:
			return index
	return -1


## CHEAP Agents for both players of [param copy]: [param profile] answers for
## [param player_id], playing no land on [param holds_lands_through_turn] or before and
## aiming at [param favored_target_ids] first; the other player gets the default AI Profile
## (A180).
static func _cheap_driver(copy: MmEngine, player_id: int, profile: AiProfile, cap: int,
		holds_lands_through_turn: int = 0, favored_target_ids: Array[int] = []) -> MmEncounterDriver:
	var agents: Dictionary[int, MmAgent] = {}
	var own: AiAgent = AiAgent.new(profile, AiAgent.Mode.CHEAP)
	own.holds_lands_through_turn = holds_lands_through_turn
	own.favored_target_ids = favored_target_ids
	agents[player_id] = own
	agents[1 - player_id] = AiAgent.new(AiProfile.new(), AiAgent.Mode.CHEAP)
	var driver: MmEncounterDriver = MmEncounterDriver.new(copy, agents)
	driver.builds_views = false
	driver.decision_cap = cap
	return driver


## Plays [param copy] on with CHEAP Agents until [param stop] returns true for it, or the game
## ends. [param profile] answers for [param player_id], aiming at [param favored_target_ids]
## first; the other player gets the default AI Profile (A180).
static func play_until(copy: MmEngine, player_id: int, profile: AiProfile, stop: Callable,
		favored_target_ids: Array[int] = []) -> void:
	_cheap_driver(copy, player_id, profile, DECISION_CAP, 0, favored_target_ids).run_until(stop)


## Plays [param copy] on with CHEAP Agents until whatever was just chosen has played out,
## as far as [param horizon] says, counted from where [param copy] is now. [param profile]
## answers for [param player_id]; the other player gets the default AI Profile (A180).
static func play_out(copy: MmEngine, player_id: int, profile: AiProfile, horizon: Horizon = Horizon.PRIORITY) -> void:
	_play_out_from(copy, player_id, profile, horizon, copy.game_state().game_turn, copy.game_state().step)


## play_out(), with [param horizon] counted from [param start_step] of Game Turn
## [param start_turn].
static func _play_out_from(copy: MmEngine, player_id: int, profile: AiProfile, horizon: Horizon, start_turn: int,
		start_step: MmTurn.Step) -> void:
	var driver: MmEncounterDriver = _cheap_driver(copy, player_id, profile, DECISION_CAP)
	var in_combat: bool = AiTiming.COMBAT_STEPS.has(start_step)
	var stop: Callable = func(running: MmEngine) -> bool:
		var state: MmGameState = running.game_state()
		if state.game_turn != start_turn:
			return true
		if horizon == Horizon.TURN:
			return false
		if in_combat:
			return not AiTiming.COMBAT_STEPS.has(state.step)
		return state.step != start_step or _has_priority_with_nothing_pending(running, player_id)
	var passes: int = 0
	while driver.run_until(stop) == MmEncounterDriver.Status.STOPPED and horizon == Horizon.STEP and not in_combat \
			and passes < DECISION_CAP:
		var state: MmGameState = copy.game_state()
		if state.game_turn != start_turn or state.step != start_step:
			return
		if copy.submit(_passing(copy.pending_decision() as PriorityDecision)) != "":
			return
		passes += 1


## Whether [param player_id] has priority on [param copy] with nothing on the stack and no
## trigger waiting to be put there: what it chose has played out.
static func _has_priority_with_nothing_pending(copy: MmEngine, player_id: int) -> bool:
	var state: MmGameState = copy.game_state()
	var pending: MmPendingDecision = copy.pending_decision()
	return pending is PriorityDecision and pending.player_id == player_id \
		and state.stack.is_empty() and state.pending_triggers.is_empty()


## The index of passing among [param decision]'s actions.
static func _passing(decision: PriorityDecision) -> int:
	for index: int in decision.actions.size():
		if decision.actions[index] is PassAction:
			return index
	return 0


## Submits [param answer] on [param copy], [param repeats] times if it is a Repeat Plan,
## rolls it out, and returns [param player_id]'s score of the result. The horizon is counted
## from the decision, before the answer is submitted, so a pass that ends the Game Turn is
## played no further than any other answer (A190, A193). With [param holds_lands],
## [param player_id] plays no land for the rest of the Game Turn, which is what holding a
## land back means.
static func score_rollout(copy: MmEngine, answer: Variant, player_id: int, profile: AiProfile, repeats: int = 1,
		holds_lands: bool = false) -> int:
	var game_turn: int = copy.game_state().game_turn
	var last_turn: int = game_turn + ROLLOUT_EXTRA_TURNS
	if submit_plan(copy, answer, repeats, player_id, profile) == 0:
		return FAILED
	_roll_out_through(copy, last_turn, player_id, profile, game_turn if holds_lands else 0)
	if copy.has_failed():
		return FAILED
	return AiBoardEvaluator.score(copy.game_state(), player_id, profile)


## Plays [param copy] on with CHEAP Agents through the rest of the current Game Turn and
## the whole next one, or until the game ends (A190). Whose turn it is does not matter.
## [param profile] answers for [param player_id]; the other player gets the default AI
## Profile (A180, A201).
static func roll_out(copy: MmEngine, player_id: int, profile: AiProfile) -> void:
	_roll_out_through(copy, copy.game_state().game_turn + ROLLOUT_EXTRA_TURNS, player_id, profile)


static func _roll_out_through(copy: MmEngine, last_turn: int, player_id: int, profile: AiProfile,
		holds_lands_through_turn: int = 0) -> void:
	var driver: MmEncounterDriver = _cheap_driver(copy, player_id, profile, ROLLOUT_DECISION_CAP, holds_lands_through_turn)
	driver.run_until(func(running: MmEngine) -> bool:
		return running.game_state().game_turn > last_turn)
