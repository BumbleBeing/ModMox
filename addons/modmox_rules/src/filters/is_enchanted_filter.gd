class_name IsEnchantedFilter
extends MmFilter
## Matches an enchanted permanent: one on the battlefield with at least one Aura attached to
## it (CR 303.4), whoever controls the Aura, as Nyx Herald's "target enchanted creature or
## enchantment creature you control" says. The permanent keeps no list of its attachments
## (ADR 0041), so this looks for an Aura on the battlefield pointing at it, as
## IsEquippedFilter does for an Equipment. Wrap it in a NotFilter for "unenchanted".


func matches(state: MmGameState, candidate: MmReference, _context: MmEffectContext) -> bool:
	if not candidate.is_object():
		return false
	var game_object: MmGameObject = state.object(candidate.id)
	if game_object == null or game_object.zone() != state.battlefield:
		return false
	for permanent: MmGameObject in state.battlefield.objects():
		if permanent.attached_to_object_id == candidate.id \
				and state.characteristics_of(permanent).subtypes.has(AttachmentRules.AURA):
			return true
	return false
