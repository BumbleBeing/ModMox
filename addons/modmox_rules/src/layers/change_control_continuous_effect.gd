class_name ChangeControlContinuousEffect
extends MmContinuousEffect
## "Gain control of [affected]" (CR 613.1b): the effect's controller controls each permanent
## it affects, in layer 2. Control is not a characteristic, so the layer engine leaves it
## alone: ControlRules works control out from these effects in timestamp order and keeps
## each permanent's controller up to date (ADR 0109). Only a resolved spell's or ability's,
## locked to what it found (CR 611.2c). Later: one a static ability generates, as an Aura's
## "You control enchanted creature".


func layer() -> Layer:
	return Layer.CONTROL


## Changes no characteristic: ControlRules applies layer 2.
func apply_to(_characteristics: MmCharacteristics, _amounts: Array[int]) -> void:
	pass
