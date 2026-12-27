class_name CastFromZoneCondition
extends MmCondition
## "If this spell was cast from a graveyard", as Secrets of the Key says, or with
## [member is_anywhere_but] "If this spell was cast from anywhere other than your hand", as
## Otterball Antics says: where the spell was moved to the stack from as it was cast
## (CR 601.2a), read from MmGameObject.cast_from_zone_kind. A copy of a spell was never cast
## (CR 707.10), so it is false for a copy either way, and false for anything but a spell.
## Later: a permanent asking how the spell it was had been cast, as "When this creature
## enters, if you cast it from your hand", once a card says so: it would read the
## cast_from_zone_kind of the spell MmGameState.cast_spell_of() finds for its source (engine
## ADR 0083's fifth addendum).

## The zone the spell was cast from, or with [member is_anywhere_but] the one it was not.
@export var zone: MmZone.Kind = MmZone.Kind.GRAVEYARD
## "Anywhere other than [zone]" instead of "[zone]".
@export var is_anywhere_but: bool = false


func is_true(state: MmGameState, context: MmEffectContext) -> bool:
	var spell: MmGameObject = state.object(context.source_object_id)
	if spell == null or spell.cast_from_zone_kind == MmGameObject.NOT_CAST:
		return false
	return (spell.cast_from_zone_kind == zone) != is_anywhere_but
