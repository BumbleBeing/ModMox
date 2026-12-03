class_name StepCondition
extends MmCondition
## "During [whose] [step]", as Closing Statement's "This spell costs {2} less to cast during
## your end step." (CR 500.1, 513.1): true while the game is in [member step] of a turn whose
## active player [member whose] names, relative to the controller of what asks (engine ADR
## 0050's fifth addendum).

## The step it is true in.
@export var step: MmTurn.Step = MmTurn.Step.END
## Whose turn it must be: YOU is "your end step".
@export var whose: MmTrigger.Whose = MmTrigger.Whose.YOU


func is_true(state: MmGameState, context: MmEffectContext) -> bool:
	return state.step == step and MmTrigger.is_whose(whose, state.active_player_id, context)
