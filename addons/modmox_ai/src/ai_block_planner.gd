class_name AiBlockPlanner
extends RefCounted
## Chooses blocks (A163), reimplementing the behavior Forge's block controller is known
## for, not its code: blocks in rounds that grow more defensive as danger rises. First
## blocks the blocker survives, trades worth making and gang blocks, chump-blocking only if
## life is in danger; if still in danger, trades and chump blocks lead; if the attack would
## be lethal, chump blocks lead. An attacker that needs two or more blockers, as one with
## menace does, is never blocked alone: only gang blocks and enough chump blockers take it.

## The most fights the Combat Oracle plays to find one attacker's gang block, when a gang
## block may hold as many blockers as it takes.
const GANG_FIGHTS: int = 24
## The most groups of blockers weighed for one attacker's gang block, fought or not.
const GANG_GROUPS: int = 2000

## Why the last plan() chose as it did, for AiAgent.explain().
var was_in_danger: bool = false
var was_lethal: bool = false

var _state: MmGameState
var _player_id: int
var _profile: AiProfile
var _decision: DeclareBlockersDecision
var _duel: Callable
var _gang: Callable
var _duel_damage: Callable
var _gangs_as_many_as_needed: bool


## [param duel] answers (attacker ID, blocker ID) with [attacker dies, blocker dies];
## [param gang], when valid, answers (attacker ID, [blocker IDs]) with that gang block's
## AiFightResult, and
## [param duel_damage] (attacker ID, blocker ID) with the damage the blocker alone leaves on
## the attacker, or AiCombatOracle.KILLED. With [param gangs_as_many_as_needed], a gang block
## may hold as many blockers as it takes (AiDifficulty.gang_blocks_as_many_as_needed).
func _init(state: MmGameState, player_id: int, profile: AiProfile, decision: DeclareBlockersDecision,
		duel: Callable, gang: Callable, duel_damage: Callable, gangs_as_many_as_needed: bool) -> void:
	_state = state
	_player_id = player_id
	_profile = profile
	_decision = decision
	_duel = duel
	_gang = gang
	_duel_damage = duel_damage
	_gangs_as_many_as_needed = gangs_as_many_as_needed


## The blocks to declare, as [blocker, attacker] pairs.
func plan() -> Array:
	var blocks: Dictionary[int, int] = {}
	_good_blocks(blocks)
	_trade_blocks(blocks, false)
	_gang_blocks(blocks)
	if _in_danger(blocks):
		was_in_danger = true
		_chump_blocks(blocks)
	if _in_danger(blocks):
		was_in_danger = true
		blocks = {}
		_good_blocks(blocks)
		_trade_blocks(blocks, true)
		_chump_blocks(blocks)
	if _is_lethal(blocks):
		was_lethal = true
		blocks = {}
		_chump_blocks(blocks)
		_good_blocks(blocks)
	var pairs: Array = []
	for blocker_id: int in blocks:
		pairs.append([blocker_id, blocks[blocker_id]])
	return pairs


## Each attacker, most dangerous first, gets a blocker that survives, or one that would
## come back as it dies, as one with undying does, preferring one that kills it, then the
## least valuable.
func _good_blocks(blocks: Dictionary[int, int]) -> void:
	for attacker_id: int in _attackers_by_threat():
		if blocks.values().has(attacker_id) or _decision.least_blockers_of(attacker_id) > 1:
			continue
		var best: int = -1
		var best_kills: bool = false
		for blocker_id: int in _free_blockers(blocks, attacker_id):
			var outcome: Array[bool] = _duel.call(attacker_id, blocker_id)
			if outcome[1] and not AiBoardEvaluator.comes_back_when_it_dies(_state, _state.object(blocker_id)):
				continue
			if best == -1 or (outcome[0] and not best_kills) \
					or (outcome[0] == best_kills and _value(blocker_id) < _value(best)):
				best = blocker_id
				best_kills = outcome[0]
		if best != -1:
			blocks[best] = attacker_id


## Blocks where both die. Worth it if the attacker is worth more, or, when
## [param when_even], at least as much.
func _trade_blocks(blocks: Dictionary[int, int], when_even: bool) -> void:
	for attacker_id: int in _attackers_by_threat():
		if blocks.values().has(attacker_id) or _decision.least_blockers_of(attacker_id) > 1:
			continue
		for blocker_id: int in _blockers_by_value(_free_blockers(blocks, attacker_id)):
			var outcome: Array[bool] = _duel.call(attacker_id, blocker_id)
			var worth: bool = _value(attacker_id) > _value(blocker_id) \
				or (when_even and _value(attacker_id) >= _value(blocker_id))
			if outcome[0] and outcome[1] and worth:
				blocks[blocker_id] = attacker_id
				break


## Blockers on an attacker that no blocker took alone: the fewest that kill it, when what
## they lose is worth less than it, even if every one of them dies (ADR 0020's addendum of
## 2026-12-14). Groups of two are tried first, then three and so on; of one size, the one that
## loses the least, the least valuable blockers first among equals. Without gangs of as many
## as needed, the first pair that kills it and one of which survives. Never on one that can't
## be blocked by more than one creature (engine ADR 0118).
func _gang_blocks(blocks: Dictionary[int, int]) -> void:
	if not _gang.is_valid():
		return
	for attacker_id: int in _attackers_by_threat():
		if blocks.values().has(attacker_id):
			continue
		var free: Array[int] = _blockers_by_value(_free_blockers(blocks, attacker_id))
		var least: int = maxi(_decision.least_blockers_of(attacker_id), 2)
		var most: int = mini(_decision.most_blockers_of(attacker_id), free.size())
		if not _gangs_as_many_as_needed:
			most = mini(most, 2)
		for blocker_id: int in _gang_on(attacker_id, free, least, most):
			blocks[blocker_id] = attacker_id


## The group of [param least] to [param most] of [param free] whose gang block on
## [param attacker_id] is worth making, of the fewest blockers, or none. With gangs of as many
## as needed, a group is fought on the Combat Oracle only if _could_kill() says it might kill
## the attacker, at most GANG_FIGHTS are fought, and of one size the one that loses the least
## is taken; without, every pair is fought and the first worth making is taken.
func _gang_on(attacker_id: int, free: Array[int], least: int, most: int) -> Array[int]:
	var fights_left: int = GANG_FIGHTS
	var groups_left: int = GANG_GROUPS
	for size: int in range(least, most + 1):
		var best: Array[int] = []
		var least_lost: int = 0
		var picks: Array[int] = []
		for index: int in size:
			picks.append(index)
		while groups_left > 0 and fights_left > 0:
			groups_left -= 1
			var group: Array[int] = []
			for index: int in picks:
				group.append(free[index])
			if not _gangs_as_many_as_needed or _could_kill(attacker_id, group):
				if _gangs_as_many_as_needed:
					fights_left -= 1
				var lost: int = _gang_loss(attacker_id, group, _gang.call(attacker_id, group))
				if lost != -1 and (best.is_empty() or lost < least_lost):
					best = group
					least_lost = lost
					if not _gangs_as_many_as_needed or lost == 0:
						return best
			if not _next_picks(picks, free.size()):
				break
		if not best.is_empty():
			return best
	var none: Array[int] = []
	return none


## Moves [param picks], indexes into a list of [param count], on to the next group of their
## size in lexicographic order. Returns false once there is none.
static func _next_picks(picks: Array[int], count: int) -> bool:
	var position: int = picks.size() - 1
	while position >= 0 and picks[position] == count - picks.size() + position:
		position -= 1
	if position < 0:
		return false
	picks[position] += 1
	for later: int in range(position + 1, picks.size()):
		picks[later] = picks[later - 1] + 1
	return true


## Whether [param group] might kill [param attacker_id]: what each of them dealt it blocking
## it alone, as the Combat Oracle played it, adds up to the damage that would kill it, or one
## of them killed it alone. One that died in its duel without killing the attacker counts its
## own combat damage at least, since it may have died before dealing any, as to first strike,
## and beside others it lives to deal it. An attacker that one creature can't block, as one
## with menace, was never fought alone, so any group might.
func _could_kill(attacker_id: int, group: Array[int]) -> bool:
	if _decision.least_blockers_of(attacker_id) > 1:
		return true
	var marked: int = _state.object(attacker_id).damage_marked
	var lethal: int = maxi(_characteristics(attacker_id).toughness - marked, 1)
	var dealt: int = 0
	for blocker_id: int in group:
		var damage: int = _duel_damage.call(attacker_id, blocker_id)
		if damage == AiCombatOracle.KILLED:
			return true
		var dealt_alone: int = damage - marked  # What it had before the fight is counted once, in lethal.
		var outcome: Array[bool] = _duel.call(attacker_id, blocker_id)
		if outcome[1]:
			dealt_alone = maxi(dealt_alone, _combat_damage(blocker_id))
		dealt += dealt_alone
	return dealt >= lethal


## The worth [param group] loses in a gang block on [param attacker_id] that came out as
## [param fight] (an AiFightResult), or -1 if the block is not worth making: the attacker
## must die, and the blockers lost be worth less than it. Without gangs of as many as needed,
## or when the Combat Oracle could not weigh every answer the other player had
## (AiFightResult.is_cut_short), one of the blockers must survive too.
func _gang_loss(attacker_id: int, group: Array[int], fight: AiFightResult) -> int:
	if not fight.dead_ids.has(attacker_id):
		return -1
	var lost: int = 0
	var survivors: int = 0
	for blocker_id: int in group:
		if fight.dead_ids.has(blocker_id):
			lost += _value(blocker_id)
		else:
			survivors += 1
	if lost >= _value(attacker_id):
		return -1
	if survivors == 0 and (not _gangs_as_many_as_needed or fight.is_cut_short):
		return -1
	return lost


## The least valuable free blockers block the biggest unblocked attackers while life is
## in danger, as many to each as it needs.
func _chump_blocks(blocks: Dictionary[int, int]) -> void:
	for attacker_id: int in _attackers_by_damage():
		if not _in_danger(blocks):
			return
		if blocks.values().has(attacker_id):
			continue
		var free: Array[int] = _blockers_by_value(_free_blockers(blocks, attacker_id))
		var needed: int = _decision.least_blockers_of(attacker_id)
		if free.size() >= needed:
			for index: int in needed:
				blocks[free[index]] = attacker_id


func _in_danger(blocks: Dictionary[int, int]) -> bool:
	return _life_after(blocks) <= _profile.life_danger_threshold


func _is_lethal(blocks: Dictionary[int, int]) -> bool:
	return _life_after(blocks) <= 0


## Life after combat damage: unblocked attackers hit, and so does a blocked trampler's damage
## beyond its blockers' toughness.
func _life_after(blocks: Dictionary[int, int]) -> int:
	var damage: int = 0
	for attacker_id: int in _decision.attacker_ids:
		var blockers: Array[int] = []
		for blocker_id: int in blocks:
			if blocks[blocker_id] == attacker_id:
				blockers.append(blocker_id)
		var assigned: int = maxi(_combat_damage(attacker_id), 0)
		if blockers.is_empty():
			damage += assigned
		elif _characteristics(attacker_id).has_ability(TrampleAbility):
			var absorbed: int = 0
			for blocker_id: int in blockers:
				absorbed += _characteristics(blocker_id).toughness
			damage += maxi(assigned - absorbed, 0)
	return _state.player(_player_id).life - damage


func _free_blockers(blocks: Dictionary[int, int], attacker_id: int) -> Array[int]:
	var free: Array[int] = []
	for blocker_id: int in _decision.candidate_blocker_ids:
		if not blocks.has(blocker_id) and (_decision.blockable_by_blocker[blocker_id] as Array).has(attacker_id):
			free.append(blocker_id)
	return free


func _attackers_by_threat() -> Array[int]:
	var attackers: Array[int] = _decision.attacker_ids.duplicate()
	attackers.sort_custom(func(first: int, second: int) -> bool: return _value(first) > _value(second))
	return attackers


func _attackers_by_damage() -> Array[int]:
	var attackers: Array[int] = _decision.attacker_ids.duplicate()
	attackers.sort_custom(func(first: int, second: int) -> bool:
		return _combat_damage(first) > _combat_damage(second))
	return attackers


func _blockers_by_value(blocker_ids: Array[int]) -> Array[int]:
	var sorted: Array[int] = blocker_ids.duplicate()
	sorted.sort_custom(func(first: int, second: int) -> bool: return _value(first) < _value(second))
	return sorted


func _value(object_id: int) -> int:
	return AiBoardEvaluator.creature_value(_state, _state.object(object_id), _profile)


func _characteristics(object_id: int) -> MmCharacteristics:
	return _state.characteristics_of(_state.object(object_id))


## The combat damage [param object_id] would assign: its power, or its toughness when an
## ability says so (CombatProcedure.combat_damage_amount()).
func _combat_damage(object_id: int) -> int:
	return CombatProcedure.combat_damage_amount(_state, _state.object(object_id))
