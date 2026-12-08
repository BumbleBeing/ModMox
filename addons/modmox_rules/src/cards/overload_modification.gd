class_name OverloadModification
extends MmModification
## "Change its text by replacing all instances of the word 'target' with the word 'each'"
## (CR 702.96a, ADR 0014), for good: the card's spell ability, and each mode of a modal one,
## keeps no target requirements, and every one of its targets becomes "each", as
## OverloadRules.overload() says. The keyword "Overload [cost]" does the same to one spell
## cast for its overload cost (engine ADR 0126).


func apply_to(definition: MmCardDefinition) -> void:
	for ability: MmAbility in definition.abilities:
		var spell: SpellAbility = ability as SpellAbility
		if spell != null:
			OverloadRules.overload(spell)
