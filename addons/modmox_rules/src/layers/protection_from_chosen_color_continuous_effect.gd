class_name ProtectionFromChosenColorContinuousEffect
extends MmContinuousEffect
## "[affected] gains protection from the color of your choice" (layer 6, CR 613.1f, engine
## ADR 0119): the color a ChooseColorEffect before it chose, fixed as it is created
## (CR 608.2h). With no color chosen it gives nothing.


func layer() -> Layer:
	return Layer.ABILITY


## The color chosen, or MmEffectContext.NO_COLOR.
func numbers(_state: MmGameState, context: MmEffectContext) -> Array[int]:
	return [context.chosen_color]


func apply_to(characteristics: MmCharacteristics, amounts: Array[int]) -> void:
	if amounts.is_empty() or amounts[0] == MmEffectContext.NO_COLOR:
		return
	var color: HasColorFilter = HasColorFilter.new()
	color.color = amounts[0] as MmCardTypes.CardColor
	var protection: ProtectionAbility = ProtectionAbility.new()
	protection.from = color
	characteristics.abilities.append(protection)
