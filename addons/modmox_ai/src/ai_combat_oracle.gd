class_name AiCombatOracle
extends RefCounted
## Answers "if these attack and these block, what happens?" by running the engine's own
## combat on a Simulation Copy (glossary "Combat Oracle", A163), so first strike, trample,
## deathtouch, protection, prevention and regeneration all come out right. Made for one
## decision: every question uses the same re-dealt world, and answers are cached.
##
## CHEAP Agents never activate abilities, so a fight they play leaves a pump unused. When the
## AI Difficulty expects activations in combat, each fight is played again with the other
## player answering the blocks with each activated ability of a permanent they control,
## activated once and as a Repeat Plan, as many times as the engine offers it up to the AI
## Difficulty's repeat_plan_length, its targets aimed at the creatures in the fight, and the
## outcome worst for the AI is the answer (ADR 0020's addendum of 2026-12-14). At most
## ANSWER_FIGHTS such fights are played for one decision, so a crowded board can't make it
## play thousands.

## What duel_damage() answers when the attacker dies.
const KILLED: int = 1 << 20
## The most fights one Oracle plays with the other player answering the blocks, beyond the
## plain fight each question gets (A159: budgets are counts, never time). Once they are spent,
## a fight is judged as it plays without an activation.
const ANSWER_FIGHTS: int = 64

var _source: MmSimulationSource
var _world_seed: int
var _profile: AiProfile
var _difficulty: AiDifficulty
var _fights: Dictionary[String, AiFightResult] = {}
var _blockable: Dictionary[int, Array] = {}
var _has_blockable: bool = false
var _answer_fights_left: int = ANSWER_FIGHTS


func _init(source: MmSimulationSource, world_seed: int, profile: AiProfile, difficulty: AiDifficulty) -> void:
	_source = source
	_world_seed = world_seed
	_profile = profile
	_difficulty = difficulty


## For the attacking player: which of the other player's creatures could block which of
## [param candidate_ids], as the engine itself would allow (blocker ID → attacker IDs).
func blockable(candidate_ids: Array[int]) -> Dictionary[int, Array]:
	if _has_blockable:
		return _blockable
	_has_blockable = true
	var copy: MmEngine = _source.simulation_copy(MmRng.new(_world_seed))
	if copy.submit(candidate_ids.duplicate()) != "":
		return _blockable
	_play_until_blocks(copy)
	var blocks: DeclareBlockersDecision = copy.pending_decision() as DeclareBlockersDecision
	if blocks != null:
		_blockable = blocks.blockable_by_blocker.duplicate(true)
	return _blockable


## [attacker dies, blocker dies] if [param blocker_id] alone blocks [param attacker_id].
func duel(attacker_id: int, blocker_id: int) -> Array[bool]:
	var attackers: Array[int] = [attacker_id]
	var result: AiFightResult = fight(attackers, [[blocker_id, attacker_id]])
	var outcome: Array[bool] = [result.dead_ids.has(attacker_id), result.dead_ids.has(blocker_id)]
	return outcome


## The damage left marked on [param attacker_id] if [param blocker_id] alone blocks it, in
## the fight duel() plays, or KILLED if the attacker dies.
func duel_damage(attacker_id: int, blocker_id: int) -> int:
	var attackers: Array[int] = [attacker_id]
	var result: AiFightResult = fight(attackers, [[blocker_id, attacker_id]])
	if result.dead_ids.has(attacker_id):
		return KILLED
	return result.damage_marked.get(attacker_id, 0)


## [attacker dies, blocker dies] if [param blocker_id] alone blocks [param attacker_id]
## while [param attacking] attack, [param attacker_id] among them, and nothing else blocks.
func duel_among(attacker_id: int, blocker_id: int, attacking: Array[int]) -> Array[bool]:
	var result: AiFightResult = fight(attacking, [[blocker_id, attacker_id]])
	var outcome: Array[bool] = [result.dead_ids.has(attacker_id), result.dead_ids.has(blocker_id)]
	return outcome


## The outcome of a combat. When the copy is at its player's attackers decision,
## [param attacker_ids] attack, and so does each creature that must (CR 508.1d); at a
## blockers decision they are already attacking and are ignored. [param blocks] are
## [blocker, attacker] pairs. When activations in combat are expected, the outcome worst for
## the AI of every answer the other player could give the blocks, while ANSWER_FIGHTS last;
## an answer activated the most times that comes out no different from no answer, by
## _harm(), is not tried once. Cut short (AiFightResult.is_cut_short) when they ran out first.
func fight(attacker_ids: Array[int], blocks: Array) -> AiFightResult:
	var key: String = "%s|%s" % [attacker_ids, blocks]
	if _fights.has(key):
		return _fights[key]
	var answers: Array[ActivateAbilityAction] = []
	var plain: AiFightResult = _fought(attacker_ids, blocks, null, 0, answers)
	var result: AiFightResult = plain
	var unused: Array[ActivateAbilityAction] = []
	var is_cut_short: bool = false
	for answer: ActivateAbilityAction in answers:
		if _answer_fights_left == 0:
			is_cut_short = true
			break
		_answer_fights_left -= 1
		var most: AiFightResult = _fought(attacker_ids, blocks, answer, _difficulty.repeat_plan_length, unused)
		result = _worse_of(result, most)
		if most.activations > 1 and _harm(most) != _harm(plain):
			if _answer_fights_left == 0:
				is_cut_short = true
				break
			_answer_fights_left -= 1
			result = _worse_of(result, _fought(attacker_ids, blocks, answer, 1, unused))
	result.is_cut_short = is_cut_short
	_fights[key] = result
	return result


## One combat, played on a fresh copy. With [param answer], the other player activates it
## [param repeats] times as a Repeat Plan once blockers are declared; without one, the
## answers they could give then are added to [param offered].
func _fought(attacker_ids: Array[int], blocks: Array, answer: ActivateAbilityAction, repeats: int,
		offered: Array[ActivateAbilityAction]) -> AiFightResult:
	var copy: MmEngine = _source.simulation_copy(MmRng.new(_world_seed))
	var result: AiFightResult = AiFightResult.new()
	var involved: Array[int] = attacker_ids.duplicate()
	for pair: Variant in blocks:
		involved.append_array(pair as Array)
	# The creatures asked about, which the other player's answer aims at first.
	var asked: Array[int] = involved.duplicate()
	var defender_id: int = 1 - _source.player_id
	var declaring: DeclareAttackersDecision = copy.pending_decision() as DeclareAttackersDecision
	if declaring != null:
		# CR 508.1d: a creature that attacks each combat if able attacks in every fight asked about.
		var declared: Array[int] = attacker_ids.duplicate()
		for required_id: int in declaring.required_ids:
			if not declared.has(required_id):
				declared.append(required_id)
				involved.append(required_id)
		if copy.submit(declared) != "":
			return result
		_play_until_blocks(copy)
	else:
		defender_id = _source.player_id
		involved.append_array(copy.game_state().combat.attackers(copy.game_state()))
	var life_before: Array[int] = [copy.game_state().player(0).life, copy.game_state().player(1).life]
	if copy.pending_decision() is DeclareBlockersDecision and copy.submit(blocks.duplicate(true)) != "":
		copy.submit([])
	if _difficulty.expects_activations_in_combat:
		_answer_blocks(copy, answer, repeats, asked, offered, result)
	AiSimulation.play_out(copy, _source.player_id, _profile)
	var state: MmGameState = copy.game_state()
	for id: int in involved:
		var survivor: MmGameObject = state.object(id)
		if survivor == null or survivor.zone() != state.battlefield:
			if not result.dead_ids.has(id):
				result.dead_ids.append(id)
		else:
			result.damage_marked[id] = survivor.damage_marked
	for player_id: int in [0, 1]:
		result.life_lost[player_id] = life_before[player_id] - state.player(player_id).life
	result.damage_to_defender = result.life_lost[defender_id]
	return result


## Plays [param copy] on, once blockers are declared, until the other player first has
## priority in this combat. There they activate [param answer] [param repeats] times, aiming
## each target at one of [param asked] where it can go, or, without an answer, the answers
## they could give are added to [param offered].
func _answer_blocks(copy: MmEngine, answer: ActivateAbilityAction, repeats: int, asked: Array[int],
		offered: Array[ActivateAbilityAction], result: AiFightResult) -> void:
	var other_id: int = 1 - _source.player_id
	AiSimulation.play_until(copy, _source.player_id, _profile, func(running: MmEngine) -> bool:
		var pending: MmPendingDecision = running.pending_decision()
		return (pending is PriorityDecision and pending.player_id == other_id) \
			or not AiTiming.COMBAT_STEPS.has(running.game_state().step))
	var decision: PriorityDecision = copy.pending_decision() as PriorityDecision
	if copy.is_over() or decision == null or decision.player_id != other_id \
			or not AiTiming.COMBAT_STEPS.has(copy.game_state().step):
		return
	if answer == null:
		offered.append_array(_answers_in(copy.game_state(), decision))
		return
	for index: int in decision.actions.size():
		var activate: ActivateAbilityAction = decision.actions[index] as ActivateAbilityAction
		if activate != null and activate.object_id == answer.object_id and activate.ability_index == answer.ability_index:
			# A180: the other player's CHEAP Agent plays with the default AI Profile. Left to
			# itself it aims at its most valuable creature, which may be nowhere near the fight.
			var profile: AiProfile = AiProfile.new()
			result.activations = AiSimulation.submit_plan(copy, index, repeats, other_id, profile, asked)
			if copy.is_casting():
				# The last activation's targets are chosen after the Repeat Plan stops.
				AiSimulation.play_until(copy, other_id, profile, func(running: MmEngine) -> bool:
					return not running.is_casting(), asked)
			return


## The activations [param decision] offers that could answer blocks: each activated ability
## of a permanent, but no mana ability and none that only adds mana. A card in a hidden hand
## was re-dealt, so what it could do is never expected.
func _answers_in(state: MmGameState, decision: PriorityDecision) -> Array[ActivateAbilityAction]:
	var answers: Array[ActivateAbilityAction] = []
	for action: MmAction in decision.actions:
		var activate: ActivateAbilityAction = action as ActivateAbilityAction
		var ability: ActivatedAbility = AiTiming.activated_ability_of(state, action)
		if activate == null or ability == null or ability.is_mana_ability() \
				or AiTiming.only_adds_mana(AiTiming.effects_of_action(state, action)):
			continue
		var source: MmGameObject = state.object(activate.object_id)
		if source != null and source.zone() == state.battlefield:
			answers.append(activate)
	return answers


## Whichever of [param first] and [param second] leaves the AI worse off; [param first] when
## they are even.
func _worse_of(first: AiFightResult, second: AiFightResult) -> AiFightResult:
	return second if _harm(second) > _harm(first) else first


## How much worse off [param result] leaves the AI: the worth of its creatures in the fight
## that died, less the other player's, and the life it lost, less theirs, each worth as the Board
## Evaluator counts it on the World before the fight, so a pump that lasts until end of turn
## counts for nothing by itself. A creature made during the fight is not counted.
func _harm(result: AiFightResult) -> int:
	var me: int = _source.player_id
	var world: MmGameState = _source.world(MmRng.new(_world_seed))
	var harm: int = _profile.life_value * (result.life_lost.get(me, 0) - result.life_lost.get(1 - me, 0))
	for dead_id: int in result.dead_ids:
		var creature: MmGameObject = world.object(dead_id)
		if creature == null:
			continue
		var worth: int = AiBoardEvaluator.creature_value(world, creature, _profile)
		harm += worth if creature.controller_id == me else -worth
	return harm


## Plays a copy on, after attackers are declared, until blockers must be declared or
## combat damage begins.
func _play_until_blocks(copy: MmEngine) -> void:
	var agents: Dictionary[int, MmAgent] = {}
	agents[0] = AiAgent.new(_profile, AiAgent.Mode.CHEAP)
	agents[1] = AiAgent.new(_profile, AiAgent.Mode.CHEAP)
	var driver: MmEncounterDriver = MmEncounterDriver.new(copy, agents)
	driver.builds_views = false
	driver.decision_cap = AiSimulation.DECISION_CAP
	driver.run_until(func(running: MmEngine) -> bool:
		return running.pending_decision() is DeclareBlockersDecision \
			or running.game_state().step != MmTurn.Step.DECLARE_ATTACKERS)
