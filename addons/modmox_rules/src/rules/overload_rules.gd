class_name OverloadRules
extends RefCounted
## Overload (CR 702.96, ADR 0014, engine ADR 0126): finding a card's OverloadAbility, and
## changing a spell ability's every "target" to "each", which both the keyword, for one
## overloaded spell, and an OverloadModification, for a card for good, do.
##
## A spell ability, and each mode of a modal one, keeps no target requirements: each moves to
## its overloaded_targets, keeping its number, and every TargetSelection of it becomes an
## OverloadedSelection of the same number however deep it lies, so the spell affects
## everything it could have targeted. An "its controller" of one then names a controller once
## for each object found. Nothing else is changed: an Adventure is a card of its own, an
## ability the spell grants and a token it creates have targets of their own, and a resource
## in a file of its own is shared as it was loaded and never changed (ADR 0004).


## The overload ability among [param characteristics]' abilities, or null for a card without
## overload.
static func overload_of(characteristics: MmCharacteristics) -> OverloadAbility:
	return characteristics.ability_of(OverloadAbility) as OverloadAbility


## Changes every "target" of [param spell] to "each" (CR 702.96a), in place. Only ever called
## on a private copy: a Card Definition being flattened, or overloaded_characteristics()'s.
static func overload(spell: SpellAbility) -> void:
	_overload(spell.targets, spell.overloaded_targets, spell.effects)
	for mode: AbilityMode in spell.modes:
		_overload(mode.targets, mode.overloaded_targets, mode.effects)


## What [param definition] has printed (MmCharacteristics.printed()) with every "target" of
## its spell ability changed to "each": the characteristics of an overloaded spell of that
## card, each spell ability a private copy, overloaded. Kept by MmGameState.overloaded_of().
static func overloaded_characteristics(definition: MmCardDefinition) -> MmCharacteristics:
	var result: MmCharacteristics = MmCharacteristics.printed(definition)
	for index: int in result.abilities.size():
		var spell: SpellAbility = result.abilities[index] as SpellAbility
		if spell == null:
			continue
		# Only the spell's own parts are copied, as a Run Card's flattening copies them; a
		# resource in a file of its own, such as a Token Definition, is shared (ADR 0004).
		var copy: SpellAbility = spell.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as SpellAbility
		overload(copy)
		result.abilities[index] = copy
	return result


## The characteristics [param card], in a hand, would have cast overloaded (CR 702.96a).
static func as_overloaded(state: MmGameState, card: MmGameObject) -> MmCharacteristics:
	return LayerEngine.outside_the_battlefield(state, card, true)


## Moves [param targets] to the end of [param overloaded] and points every TargetSelection
## among [param effects] at its new place there.
static func _overload(targets: Array[TargetRequirement], overloaded: Array[TargetRequirement], effects: Array[MmEffect]) -> void:
	if targets.is_empty():
		return
	var first: int = overloaded.size()
	overloaded.append_array(targets)
	targets.clear()
	for effect: MmEffect in effects:
		_rewrite(effect, first)


## Changes every TargetSelection held anywhere under [param resource] into the
## OverloadedSelection of the requirement [param first] places later, and returns whether it
## changed any.
static func _rewrite(resource: Resource, first: int) -> bool:
	var changed: bool = false
	for property: Dictionary in resource.get_property_list():
		var usage: int = property["usage"] as int
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or usage & PROPERTY_USAGE_STORAGE == 0:
			continue
		var property_name: StringName = property["name"] as StringName
		# Variant: a property of any part of an effect, a Resource, a list or plain data.
		var value: Variant = resource.get(property_name)
		if value is Array:
			var list: Array = value as Array
			for index: int in list.size():
				# A list of plain data, such as the card types an effect adds, holds no selection.
				if not list[index] is Resource:
					continue
				var element: Resource = list[index] as Resource
				var replacement: OverloadedSelection = _replacement(element, first)
				if replacement != null:
					list[index] = replacement
					changed = true
				elif _is_its_own(element):
					changed = _rewrite(element, first) or changed
		elif value is Resource:
			var part: Resource = value as Resource
			var replacement: OverloadedSelection = _replacement(part, first)
			if replacement != null:
				resource.set(property_name, replacement)
				changed = true
			elif _is_its_own(part):
				changed = _rewrite(part, first) or changed
	var controller: ControllerOfSelection = resource as ControllerOfSelection
	if changed and controller != null:
		controller.is_once_for_each = true
	return changed


## The OverloadedSelection that takes the place of [param part], or null when it is not a
## TargetSelection.
static func _replacement(part: Resource, first: int) -> OverloadedSelection:
	var targeted: TargetSelection = part as TargetSelection
	if targeted == null:
		return null
	var overloaded: OverloadedSelection = OverloadedSelection.new()
	overloaded.overloaded_index = first + targeted.target_index
	return overloaded


## Whether [param part] belongs to the spell's own text: not an ability or card of its own,
## and not a file of its own, shared as it was loaded (ADR 0004).
static func _is_its_own(part: Resource) -> bool:
	return part != null and part.resource_path.is_empty() and not part is MmAbility and not part is MmCardDefinition
