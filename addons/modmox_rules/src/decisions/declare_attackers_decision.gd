class_name DeclareAttackersDecision
extends MmPendingDecision
## The active player chooses which of their creatures attack (CR 508.1a). Every attacker
## attacks the one opponent (ADR 0001). Answer: an Array of distinct object IDs from
## [member candidate_ids], of any length, holding every one of [member required_ids]; an
## empty Array declares no attackers (ADR 0016).

## The creatures that may attack, in ID order.
var candidate_ids: Array[int]
## The candidates that must attack, in ID order: each attacks each combat if able (CR 508.1d).
var required_ids: Array[int] = []


func _init(deciding_player_id: int, attacker_candidate_ids: Array[int], required_attacker_ids: Array[int] = []) -> void:
	super(deciding_player_id)
	candidate_ids = attacker_candidate_ids.duplicate()
	required_ids = required_attacker_ids.duplicate()


func validate(answer: Variant) -> String:
	var error: String = _check_distinct_ids(answer, ANY_COUNT, candidate_ids)
	if error != "":
		return error
	# CR 508.1d: each requirement is obeyed. No restriction in the game limits creatures
	# together (CR 508.1c), so every candidate that must attack can.
	for id: int in required_ids:
		if not (answer as Array).has(id):
			return "Object %d attacks each combat if able." % id
	return ""


func describe() -> String:
	return "player %d: declare attackers from %s" % [player_id, candidate_ids]
