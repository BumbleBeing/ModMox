class_name DivideAmongTargetsDecision
extends MmPendingDecision
## The caster of a spell or ability that divides an amount among its targets says how, as it
## is cast, once those targets are chosen (CR 601.2d, engine ADR 0115): "Distribute four +1/+1
## counters among up to four target creatures you control." Asked only with two targets or
## more; one target is given it all. Answer: an Array of amounts, one for each of
## [member targets] in order, each at least one, adding up to [member amount] (ADR 0016).

var stack_object_id: int
## The target requirement whose targets it is divided among.
var target_index: int
## What is divided, read as the targets were chosen.
var amount: int
## Its targets, in the order chosen.
var targets: Array[MmReference]
## Whether damage is divided, rather than counters.
var is_damage: bool
## For counters: their kind.
var counter_kind: MmCounter.Kind
## For damage: how much each target needs to be destroyed, its toughness less the damage
## already marked on it, at least one; for a target player, the life they have, at least one
## (CR 704.5a, engine ADR 0115's third addendum). Empty for counters.
var lethal_amounts: Array[int]


func _init(deciding_player_id: int, object_id: int, requirement_index: int, divided: int,
		chosen: Array[MmReference], divides_damage: bool, lethal: Array[int],
		kind: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE) -> void:
	super(deciding_player_id)
	stack_object_id = object_id
	target_index = requirement_index
	amount = divided
	targets = chosen.duplicate()
	is_damage = divides_damage
	lethal_amounts = lethal.duplicate()
	counter_kind = kind


func validate(answer: Variant) -> String:
	if typeof(answer) != TYPE_ARRAY:
		return "Expected a list of amounts, got %s." % type_string(typeof(answer))
	var shares: Array = answer
	if shares.size() != targets.size():
		return "Give one amount for each of the %d targets." % targets.size()
	var total: int = 0
	for entry: Variant in shares:
		if typeof(entry) != TYPE_INT or (entry as int) < 1:
			return "%s is not an amount; each target gets at least one (CR 601.2d)." % [entry]
		total += entry as int
	if total != amount:
		return "Divide exactly %d, not %d." % [amount, total]
	return ""


func describe() -> String:
	return "player %d: divide %d %s among %d targets of object %d" % [player_id, amount,
		"damage" if is_damage else "counters", targets.size(), stack_object_id]
