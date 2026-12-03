class_name ChooseColorDecision
extends MmPendingDecision
## The controller of a resolving spell or ability chooses a color as a ChooseColorEffect
## begins (CR 608.2d, engine ADR 0119), such as the color Feat of Resistance gives
## protection from. Answer: the index of the chosen color in [member colors].

## Every color, in WUBRG order, the order of MmCardTypes.CardColor (CR 105.1).
const ALL: Array[MmCardTypes.CardColor] = [MmCardTypes.CardColor.WHITE, MmCardTypes.CardColor.BLUE,
	MmCardTypes.CardColor.BLACK, MmCardTypes.CardColor.RED, MmCardTypes.CardColor.GREEN]

## The spell or ability asking.
var stack_object_id: int
## The colors that may be chosen: every one (ALL), shared rather than copied.
var colors: Array[MmCardTypes.CardColor]


func _init(deciding_player_id: int, object_id: int) -> void:
	super(deciding_player_id)
	stack_object_id = object_id
	colors = ALL


func validate(answer: Variant) -> String:
	return _check_choice(answer, colors.size())


func describe() -> String:
	return "player %d: choose a color for object %d" % [player_id, stack_object_id]
