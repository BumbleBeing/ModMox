class_name BecomeCopyContinuousEffect
extends MmContinuousEffect
## "[affected] becomes a copy of [copied]" (layer 1, CR 613.2a, 707.2), and with
## [member keeps_this_ability] ", except it has this ability" (CR 707.9b), as the Mirroring
## Mod's "This creature becomes a copy of another target creature, except it has this
## ability" says. Created by a resolving ability (CreateContinuousEffect), it fixes as it
## begins the copiable values of what [member copied] finds (MmGameState.copiable_values_of()),
## with the ability that created it among them when it keeps it, and the objects it affects
## take those values for as long as it lasts. What becomes of the copied object afterward
## changes nothing. Counters, damage, being tapped, attachments, control and every other
## continuous effect are no copiable values, so they still apply over the copy.
## Later: a copy effect from a static ability, as "enters as a copy" makes, once a card has
## one (CR 707.5).

## What it copies: the first object found, such as the target of "another target creature".
@export var copied: MmSelection
## ", except it has this ability": the ability that created it is part of what its objects
## become (CR 707.9b), so a copy of one of them has it too.
@export var keeps_this_ability: bool = false


func layer() -> Layer:
	return Layer.COPY


## Its change is made before every layer's, by starting each object it affects from the
## copiable values it fixed (LayerEngine), so there is nothing left to change here.
func apply_to(_characteristics: MmCharacteristics, _amounts: Array[int]) -> void:
	pass


func selections() -> Array[MmSelection]:
	return [affected, copied]


## What its objects become, worked out as it begins in [param context]: the copiable values
## of the object [member copied] finds on the battlefield, with this ability added when it
## keeps it, then what those values were first made from, a card's definition or a Token
## Definition however many copies lie between, so the GUI can draw it. Empty when
## [member copied] finds nothing there.
func values_of(state: MmGameState, context: MmEffectContext) -> Array[MmCardDefinition]:
	var source: MmGameObject = null
	for found: MmReference in copied.select(state, context):
		var game_object: MmGameObject = state.object(found.id) if found.is_object() else null
		if game_object != null and game_object.zone() == state.battlefield:
			source = game_object
			break
	if source == null:
		return []
	var values: MmCardDefinition = state.copiable_values_of(source)
	var made_from: MmCardDefinition = state.copied_from(source)
	if made_from == null:
		made_from = source.definition
	var resolving: MmGameObject = state.object(context.own_object_id) if context.own_object_id != 0 else null
	if keeps_this_ability and resolving != null and resolving.ability != null:
		# ADR 0004: never change a definition that may be shared; this one is the copy's own.
		var with_it: MmCardDefinition = values.duplicate() as MmCardDefinition
		with_it.abilities = values.abilities.duplicate()
		with_it.abilities.append(resolving.ability)
		with_it.original = values.original
		values = with_it
	return [values, made_from]
