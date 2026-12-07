class_name LoseAbilitiesContinuousEffect
extends MmContinuousEffect
## "[affected] lose(s) [abilities]" (layer 6, CR 613.1f), as Rebel Salvo's "That permanent
## loses indestructible until end of turn". Each ability is named as
## GainAbilitiesContinuousEffect names what it grants, by an ability of its kind, and every
## ability of that kind goes, however many instances it has and wherever they came from
## (CR 113.10): the same question MmCharacteristics.has_ability() asks, so nothing finds one
## afterward. One given later in timestamp order is had again (CR 613.7; engine ADR 0018,
## "losing a named ability"), as by an Equipment that becomes attached after the loss
## (CR 613.7e).
# Later: an ability told apart by what it holds, as protection from red or ward {2}, matched
# by that too, once a card loses one.

@export var abilities: Array[MmAbility] = []


func layer() -> Layer:
	return Layer.ABILITY


func apply_to(characteristics: MmCharacteristics, _amounts: Array[int]) -> void:
	var kept: Array[MmAbility] = []
	for ability: MmAbility in characteristics.abilities:
		if not _is_lost(ability):
			kept.append(ability)
	characteristics.abilities = kept


## Whether [param ability] is of a kind this takes away.
func _is_lost(ability: MmAbility) -> bool:
	for lost: MmAbility in abilities:
		if is_instance_of(ability, lost.get_script()):
			return true
	return false
