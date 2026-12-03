class_name ChooseOddOrEvenDecision
extends MmPendingDecision
## The controller of a resolving spell or ability chooses odd or even as a
## ChooseOddOrEvenEffect begins (CR 608.2d, engine ADR 0119), as Extinction Event asks.
## Answer: a Choice value.

enum Choice { ODD, EVEN }

## The spell or ability asking.
var stack_object_id: int
## For each Choice, in order: the IDs of the objects the effects after the choice would
## reach were it chosen now, in ascending order, so a player can see what each answer does.
## Each entry is an Array of int.
var reached: Array[Array] = [[], []]


func _init(deciding_player_id: int, object_id: int) -> void:
	super(deciding_player_id)
	stack_object_id = object_id


## Whether a mana value of [param mana_value] is of the quality [param parity], a Choice.
## Zero is even (CR 202.3).
static func is_of_parity(mana_value: int, parity: int) -> bool:
	return (mana_value % 2 == 0) == (parity == Choice.EVEN)


func validate(answer: Variant) -> String:
	return _check_choice(answer, Choice.size())


func describe() -> String:
	return "player %d: choose odd or even for object %d" % [player_id, stack_object_id]
