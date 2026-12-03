class_name CombatSelection
extends RefCounted
## The Hero's half-made answer to one combat decision: the attackers chosen so far, the
## blocks paired so far, or how much damage each recipient has been given. Declaring
## attackers, declaring blockers and dividing combat damage are each answered all at once
## (ADR 0016), so the clicks that build an answer change this and nothing else, until the
## Hero confirms. Dividing what a spell divides among its targets is answered the same way,
## with a stepper on each target (engine ADR 0115, game ADR 0113). The Encounter Screen keeps it outside the nodes it redraws, and makes a
## new one when the decision changes (A322).

var _decision: MmPendingDecision = null
var _attackers: Array[int] = []
## [blocker ID, attacker ID] pairs, in the order they were made.
var _pairs: Array = []
## The blockers picked up and waiting for their attacker, in the order they were clicked.
var _picked: Array[int] = []
## The [blocker ID, attacker ID] pairs that made the last click illegal.
var _refused: Array = []
var _amounts: Array[int] = []
## What the selection was before each change, for undo().
var _history: Array = []


## Whether [param decision] is of a kind answered through a selection.
static func covers(decision: MmPendingDecision) -> bool:
	return decision is DeclareAttackersDecision or decision is DeclareBlockersDecision or decision is DivideCombatDamageDecision \
		or decision is DivideAmongTargetsDecision


## An empty selection for [param decision], or one that selects nothing if the decision is
## of another kind or null. Declaring attackers starts with those that must attack chosen
## (CR 508.1d), and dividing damage from default_split().
func _init(decision: MmPendingDecision = null) -> void:
	_decision = decision if covers(decision) else null
	if _decision is DeclareAttackersDecision:
		_attackers = (_decision as DeclareAttackersDecision).required_ids.duplicate()
	elif _decision is DivideCombatDamageDecision:
		_amounts = default_split(_decision as DivideCombatDamageDecision)
	elif _decision is DivideAmongTargetsDecision:
		_amounts = target_split(_decision as DivideAmongTargetsDecision)


## How to divide the damage before the Hero changes anything: lethal damage to as many
## recipients as it reaches, in the order they stand. What is left over goes to the attacked
## player with trample, once every blocker has lethal damage (CR 702.19b), and otherwise to
## the first blocker that is still alive, or to the first of all.
static func default_split(divide: DivideCombatDamageDecision) -> Array[int]:
	var amounts: Array[int] = []
	var left: int = divide.amount
	var is_short: bool = false
	for index: int in divide.recipients.size():
		var lethal: int = divide.lethal_amounts[index] if index < divide.lethal_amounts.size() else 0
		var given: int = lethal if lethal > 0 and left >= lethal else 0
		is_short = is_short or given < lethal
		amounts.append(given)
		left -= given
	if left > 0 and not amounts.is_empty():
		var onto: int = 0
		if divide.includes_player() and not is_short:
			onto = amounts.size() - 1
		else:
			var blocker_count: int = amounts.size() - 1 if divide.includes_player() else amounts.size()
			for index: int in blocker_count:
				if amounts[index] == 0:
					onto = index
					break
		amounts[onto] += left
	return amounts


## How a spell's division among its targets starts (game ADR 0113): one to each target, as
## each must have, then counters one at a time from the first chosen, and damage lethal to
## each in the order chosen with what is left onto the first still alive, or the first of all.
static func target_split(divide: DivideAmongTargetsDecision) -> Array[int]:
	var amounts: Array[int] = []
	for target: MmReference in divide.targets:
		amounts.append(1)
	var left: int = divide.amount - amounts.size()
	if amounts.is_empty() or left <= 0:
		return amounts
	if not divide.is_damage:
		for given: int in left:
			amounts[given % amounts.size()] += 1
		return amounts
	for index: int in amounts.size():
		var more: int = mini(maxi(divide.lethal_amounts[index] - amounts[index], 0), left)
		amounts[index] += more
		left -= more
	var onto: int = 0
	for index: int in amounts.size():
		if amounts[index] < divide.lethal_amounts[index]:
			onto = index
			break
	amounts[onto] += left
	return amounts


## Whether this selection is for [param decision], and so should be kept across a redraw.
func is_for(decision: MmPendingDecision) -> bool:
	return decision == _decision


## Whether there is a combat decision being answered here.
func is_active() -> bool:
	return _decision != null


func attacker_ids() -> Array[int]:
	return _attackers.duplicate()


## The [blocker ID, attacker ID] pairs made so far.
func pairs() -> Array:
	return _pairs.duplicate(true)


## The blockers picked up and waiting for their attacker, in the order they were clicked.
func picked_ids() -> Array[int]:
	return _picked.duplicate()


## Why the last click assigned nothing: the [blocker ID, attacker ID] pairs of the group
## picked up that are not legal blocks (A432). Empty once anything else is clicked.
func refused() -> Array:
	return _refused.duplicate(true)


func amounts() -> Array[int]:
	return _amounts.duplicate()


## What the amounts are given to: the recipients of combat damage, or the targets of a spell
## that divides among them. Empty for any other decision.
func recipients() -> Array[MmReference]:
	if _decision is DivideCombatDamageDecision:
		return (_decision as DivideCombatDamageDecision).recipients.duplicate()
	if _decision is DivideAmongTargetsDecision:
		return (_decision as DivideAmongTargetsDecision).targets.duplicate()
	return []


## Whether a spell's division among its targets is being answered, rather than combat.
func is_dividing_targets() -> bool:
	return _decision is DivideAmongTargetsDecision


## The attackers [param blocker_id] has been paired with.
func blocks_of(blocker_id: int) -> Array[int]:
	var found: Array[int] = []
	for pair: Array in _pairs:
		if pair[0] == blocker_id:
			found.append(pair[1])
	return found


## Whether Game Object [param object_id] has been chosen to attack or paired to block, so
## it stands forward in the lane.
func is_chosen(object_id: int) -> bool:
	return _attackers.has(object_id) or not blocks_of(object_id).is_empty()


## Whether clicking Game Object [param object_id] changes the selection: a creature that
## may attack and need not (CR 508.1d), a creature that may block, or, while blockers are
## picked up, an attacker one of them can block.
func is_clickable(object_id: int) -> bool:
	if _decision is DeclareAttackersDecision:
		var attackers: DeclareAttackersDecision = _decision as DeclareAttackersDecision
		return attackers.candidate_ids.has(object_id) and not attackers.required_ids.has(object_id)
	if _decision is DeclareBlockersDecision:
		return (_decision as DeclareBlockersDecision).candidate_blocker_ids.has(object_id) or target_ids().has(object_id)
	return false


## While blockers are picked up: the attackers any of them can still be paired with or
## taken off, which glow as targets (A313, A431). A blocker at its limit offers only those
## it already blocks.
func target_ids() -> Array[int]:
	var targets: Array[int] = []
	var blocks: DeclareBlockersDecision = _decision as DeclareBlockersDecision
	if blocks == null:
		return targets
	for attacker_id: int in blocks.attacker_ids:
		for blocker_id: int in _picked:
			if _can_take(blocks, blocker_id, attacker_id):
				targets.append(attacker_id)
				break
	return targets


## Clicks Game Object [param object_id]. A creature that may attack is chosen, or put back;
## one that must attack stays chosen.
## A creature that may block is picked up, joining any already picked up (A430). One that
## already blocks, or is picked up, is taken off its blocks and put down with that one
## click, and the rest stay in hand (A433). An attacker is paired with what is picked up.
## One blocker that blocks one attacker is put down, and one that may block several has
## that pairing switched and stays picked up (A323). Several are all paired with the
## attacker and put down, unless one of them cannot block it: then nothing is paired, they
## stay picked up, and refused() says which (A432). Returns whether anything changed.
func click(object_id: int) -> bool:
	if not is_clickable(object_id):
		return false
	_refused = []
	if _decision is DeclareAttackersDecision:
		_remember()
		if _attackers.has(object_id):
			_attackers.erase(object_id)
		else:
			_attackers.append(object_id)
		return true
	var blocks: DeclareBlockersDecision = _decision as DeclareBlockersDecision
	if blocks.candidate_blocker_ids.has(object_id):
		_remember()
		if _picked.has(object_id) or not blocks_of(object_id).is_empty():
			_unassign(object_id)
			_picked.erase(object_id)
		else:
			_picked.append(object_id)
		return true
	if _picked.size() > 1:
		return _pair_group(blocks, object_id)
	_remember()
	var blocker_id: int = _picked[0]
	if blocks.most_blocks_by_blocker.get(blocker_id, 1) <= 1:
		_unassign(blocker_id)
		_pairs.append([blocker_id, object_id])
		_picked.clear()
	elif blocks_of(blocker_id).has(object_id):
		_pairs = _pairs.filter(func(pair: Array) -> bool: return not (pair[0] == blocker_id and pair[1] == object_id))
	else:
		_pairs.append([blocker_id, object_id])
	return true


## A click on empty board: every blocker picked up is put down with its blocks taken off
## (A314, A434). Returns whether any was picked up.
func put_down() -> bool:
	if _picked.is_empty():
		return false
	_refused = []
	_remember()
	for blocker_id: int in _picked:
		_unassign(blocker_id)
	_picked.clear()
	return true


## Chooses every creature that may attack, without confirming (A311).
func select_all() -> bool:
	var attackers: DeclareAttackersDecision = _decision as DeclareAttackersDecision
	if attackers == null or _attackers.size() == attackers.candidate_ids.size():
		return false
	_remember()
	_attackers = attackers.candidate_ids.duplicate()
	return true


## Whether clear_attackers() would put any attacker back: one is chosen that need not attack.
func can_clear_attackers() -> bool:
	var attackers: DeclareAttackersDecision = _decision as DeclareAttackersDecision
	return attackers != null and _attackers.size() > attackers.required_ids.size()


## Puts every chosen attacker back, without confirming (A496), but those that must attack
## (CR 508.1d).
func clear_attackers() -> bool:
	if not can_clear_attackers():
		return false
	_remember()
	_attackers = (_decision as DeclareAttackersDecision).required_ids.duplicate()
	return true


## How much of the damage has not been given to anyone yet.
func left_to_assign() -> int:
	var left: int = 0
	if _decision is DivideCombatDamageDecision:
		left = (_decision as DivideCombatDamageDecision).amount
	elif _decision is DivideAmongTargetsDecision:
		left = (_decision as DivideAmongTargetsDecision).amount
	else:
		return 0
	for amount: int in _amounts:
		left -= amount
	return left


## Whether recipient [param index] can be given one more: there is damage left, and for the
## attacked player, every blocker already has lethal damage (CR 702.19b).
func can_raise(index: int) -> bool:
	if _decision is DivideAmongTargetsDecision:
		return index >= 0 and index < _amounts.size() and left_to_assign() > 0
	var divide: DivideCombatDamageDecision = _decision as DivideCombatDamageDecision
	if divide == null or index < 0 or index >= _amounts.size() or left_to_assign() <= 0:
		return false
	if divide.recipients[index].is_player():
		for blocker: int in divide.lethal_amounts.size():
			if _amounts[blocker] < divide.lethal_amounts[blocker]:
				return false
	return true


## Whether recipient [param index] can be given one less. A blocker cannot drop below
## lethal while the attacked player has been given damage, nor a spell's target below one
## (CR 601.2d).
func can_lower(index: int) -> bool:
	if _decision is DivideAmongTargetsDecision:
		return index >= 0 and index < _amounts.size() and _amounts[index] > 1
	var divide: DivideCombatDamageDecision = _decision as DivideCombatDamageDecision
	if divide == null or index < 0 or index >= _amounts.size() or _amounts[index] <= 0:
		return false
	if divide.includes_player() and index < divide.lethal_amounts.size() and _amounts.back() > 0:
		return _amounts[index] > divide.lethal_amounts[index]
	return true


## Gives recipient [param index] one more ([param change] 1) or one less (-1).
func change_amount(index: int, change: int) -> bool:
	if (change > 0 and not can_raise(index)) or (change < 0 and not can_lower(index)) or change == 0:
		return false
	_remember()
	_amounts[index] += signi(change)
	return true


## Whether recipient [param index] has been given at least lethal damage (A319).
func is_lethal(index: int) -> bool:
	var lethal: Array[int] = []
	if _decision is DivideCombatDamageDecision:
		lethal = (_decision as DivideCombatDamageDecision).lethal_amounts
	elif _decision is DivideAmongTargetsDecision:
		lethal = (_decision as DivideAmongTargetsDecision).lethal_amounts
	if index < 0 or index >= lethal.size():
		return false
	return lethal[index] > 0 and _amounts[index] >= lethal[index]


## Whether the answer can be given: always for attackers, for blockers unless an attacker
## has fewer blockers than it needs (menace, CR 702.111b), and for a division once all of
## the damage is assigned.
func is_complete() -> bool:
	if _decision is DivideCombatDamageDecision or _decision is DivideAmongTargetsDecision:
		return left_to_assign() == 0
	if _decision is DeclareBlockersDecision:
		return _short_blocked_ids().is_empty()
	return _decision != null


## The answer this selection gives its decision: attacker IDs in ID order, the pairs, or
## the amounts.
func answer() -> Variant:
	if _decision is DeclareAttackersDecision:
		var ids: Array[int] = _attackers.duplicate()
		ids.sort()
		return ids
	if _decision is DeclareBlockersDecision:
		return _pairs.duplicate(true)
	return _amounts.duplicate()


## What the confirm button reads (A310, A317, A318), or "" with no combat decision.
func confirm_text() -> String:
	if _decision is DeclareAttackersDecision:
		return "No attacks" if _attackers.is_empty() else "Attack with %d" % _attackers.size()
	if _decision is DeclareBlockersDecision:
		return "No blocks" if _pairs.is_empty() else "Confirm blocks"
	if _decision is DivideCombatDamageDecision:
		return "Assign damage"
	if _decision is DivideAmongTargetsDecision:
		return "Assign damage" if (_decision as DivideAmongTargetsDecision).is_damage else "Distribute counters"  # Game ADR 0113.
	return ""


## What the Info Panel adds under its prompt: that a creature with menace needs two or
## more blockers while one has fewer, or how blocking is done until the first block is made
## (A326).
func hint() -> String:
	if not _decision is DeclareBlockersDecision:
		return ""
	if not _short_blocked_ids().is_empty():
		return "A creature with menace needs two or more blockers."
	if _pairs.is_empty():
		return "Click one or more creatures, then the attacker they block."
	return ""


func can_undo() -> bool:
	return not _history.is_empty()


## Takes back the last change (A320). Returns false when there is none, so the caller can
## undo the previous answer instead.
func undo() -> bool:
	if _history.is_empty():
		return false
	var before: Array = _history.pop_back()
	_attackers.assign(before[0])
	_pairs = before[1]
	_picked.assign(before[2])
	_refused = []
	_amounts.assign(before[3])
	return true


func _remember() -> void:
	_history.append([_attackers.duplicate(), _pairs.duplicate(true), _picked.duplicate(), _amounts.duplicate()])


## The attackers blocked so far by fewer creatures than they need, in ID order.
func _short_blocked_ids() -> Array[int]:
	var blocks: DeclareBlockersDecision = _decision as DeclareBlockersDecision
	var short: Array[int] = []
	for attacker_id: int in blocks.attacker_ids:
		var count: int = _pairs.filter(func(pair: Array) -> bool: return pair[1] == attacker_id).size()
		if count > 0 and count < blocks.least_blockers_of(attacker_id):
			short.append(attacker_id)
	return short


func _unassign(blocker_id: int) -> void:
	_pairs = _pairs.filter(func(pair: Array) -> bool: return pair[0] != blocker_id)


## Whether [param blocker_id] can be paired with [param attacker_id] as things stand: it
## can block it, and either blocks it already or has a block to spare on an attacker with
## room for one more blocker (engine ADR 0118).
func _can_take(blocks: DeclareBlockersDecision, blocker_id: int, attacker_id: int) -> bool:
	if not (blocks.blockable_by_blocker.get(blocker_id, []) as Array).has(attacker_id):
		return false
	var already: Array[int] = blocks_of(blocker_id)
	if already.has(attacker_id):
		return true
	return already.size() < blocks.most_blocks_by_blocker.get(blocker_id, 1) \
		and _blockers_of(attacker_id).size() < blocks.most_blockers_of(attacker_id)


## The blockers paired with [param attacker_id] so far.
func _blockers_of(attacker_id: int) -> Array[int]:
	var found: Array[int] = []
	for pair: Array in _pairs:
		if pair[1] == attacker_id:
			found.append(pair[0])
	return found


## Pairs every blocker picked up with [param attacker_id] and puts them down, or pairs none
## and fills _refused if any of them cannot block it (A432).
func _pair_group(blocks: DeclareBlockersDecision, attacker_id: int) -> bool:
	# Room for each of them on an attacker that can't be blocked by more than one creature
	# counts those picked up before it.
	var room: int = blocks.most_blockers_of(attacker_id) - _blockers_of(attacker_id).size()
	for blocker_id: int in _picked:
		if not _can_take(blocks, blocker_id, attacker_id) \
				or (not blocks_of(blocker_id).has(attacker_id) and room <= 0):
			_refused.append([blocker_id, attacker_id])
		elif not blocks_of(blocker_id).has(attacker_id):
			room -= 1
	if not _refused.is_empty():
		return false
	_remember()
	for blocker_id: int in _picked:
		if not blocks_of(blocker_id).has(attacker_id):
			_pairs.append([blocker_id, attacker_id])
	_picked.clear()
	return true
