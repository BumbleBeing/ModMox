class_name ContinuousEffectEndedEvent
extends MmEvent
## One continuous effect a resolved spell or ability created ends, the one created at
## [member timestamp], as "for as long as you control this creature" does once its controller
## no longer controls the creature (CR 611.2b, ADR 0109).

var timestamp: int


func _init(ending_timestamp: int) -> void:
	timestamp = ending_timestamp


func apply(state: MmGameState) -> void:
	state.end_continuous_effect(timestamp)


func describe() -> String:
	return "CONTINUOUS EFFECT ENDED: created at %d" % timestamp
