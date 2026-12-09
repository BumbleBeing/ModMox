class_name TokenArt
extends RefCounted
## Finds which tokens a card makes and which Scryfall token has their art (game ADR 0045). A
## token's art is the art of the token its creating card's first printing names among its
## related parts, so Prideful Parent's Cat is Foundations' own Cat token.


## The Token Definitions, each loaded from its file, that [param definition]'s abilities
## create, its Adventure's after its own (engine ADR 0078), in the order they are written
## and each once.
static func tokens_made_by(definition: MmCardDefinition) -> Array[MmCardDefinition]:
	var found: Array[MmCardDefinition] = []
	var abilities: Array[MmAbility] = definition.abilities.duplicate()
	if definition.adventure != null:
		abilities.append_array(definition.adventure.abilities)
	for ability: MmAbility in abilities:
		var effects: Array[MmEffect] = []
		if ability is SpellAbility:
			effects.append_array((ability as SpellAbility).effects)
		elif ability is TriggeredAbility:
			effects.append_array((ability as TriggeredAbility).effects)
		elif ability is ActivatedAbility:
			effects.append_array((ability as ActivatedAbility).effects)
		for mode: AbilityMode in ability.modes_or_none():
			effects.append_array(mode.effects)  # A modal spell's or triggered ability's (ADR 0046).
		for wrapped: MmEffect in effects:
			var effect: MmEffect = _offered(wrapped)
			var create: CreateTokenEffect = effect as CreateTokenEffect
			if create != null and create.token != null and create.token.resource_path != "" and not found.has(create.token):
				found.append(create.token)
	return found


## Where the picture of a flip token's upper face lies in Scryfall's art crop of it, as
## fractions of its width and height: the panel at its left, below the type line, measured
## from the Wicked Role's (684 × 570). Scryfall prints Role tokens two to a flip card.
const FLIP_ART_PANEL: Rect2 = Rect2(0.0, 0.116, 0.346, 0.535)


## The tokens, by Scryfall ID, whose art crop runs down over the type line and rules text
## printed on the picture, with how much of the crop's height lies above the type line.
## The Lost Caverns of Ixalan's Map is printed so, and its art crop reads "Token Artifact —
## Map" along its bottom (game ADR 0045).
const ART_ABOVE_TYPE_LINE: Dictionary[String, float] = {
	"64839118-09d2-4645-9d3c-f80755ac781f": 0.786,  # Map, The Lost Caverns of Ixalan token 17.
}


## Whether the art crop of [param token_card], a Scryfall card object, holds more than its
## art, and is cut by art_of().
static func is_cut(token_card: Dictionary) -> bool:
	return token_card.get("layout", "") == "flip" or ART_ABOVE_TYPE_LINE.has(str(token_card.get("id", "")))


## The art in [param image], the art crop of [param token_card], a Scryfall card object: for
## a flip token, its upper face's art panel (FLIP_ART_PANEL), since its art crop is the whole
## face, rules text and all; for one printed with its type line over its picture, the crop
## above that line (ART_ABOVE_TYPE_LINE); for any other token, the art crop itself.
static func art_of(token_card: Dictionary, image: Image) -> Image:
	var id: String = str(token_card.get("id", ""))
	if ART_ABOVE_TYPE_LINE.has(id):
		return image.get_region(Rect2i(0, 0, image.get_width(), roundi(image.get_height() * ART_ABOVE_TYPE_LINE[id])))
	if token_card.get("layout", "") != "flip":
		return image
	var size: Vector2 = Vector2(image.get_size())
	var panel: Rect2i = Rect2i(Vector2i((FLIP_ART_PANEL.position * size).round()),
		Vector2i((FLIP_ART_PANEL.size * size).round()))
	return image.get_region(panel)


## The art key of [param token]: "tokens/" and its file's name.
static func key_of(token: MmCardDefinition) -> String:
	return ArtLibrary.token_key(token.resource_path.get_file().get_basename())


## Where the picture of a flip token's lower face lies in its whole card, Scryfall's "png",
## turned upside down so that face reads upright, as fractions of its width and height:
## measured from Monster // Sorcerer (744 × 1040). The art crop holds only the upper face,
## so a lower face's art is cut from the whole card. Its panel is the upper face's
## (FLIP_ART_PANEL) moved 5 pixels left and 32 down, as the lower face is printed.
const FLIP_LOWER_ART_PANEL: Rect2 = Rect2(0.0336, 0.2097, 0.3181, 0.2932)


## The art of a flip token's lower face in [param card], the image of its whole card.
static func lower_face_art_of(card: Image) -> Image:
	var turned: Image = card.duplicate() as Image
	turned.rotate_180()
	var size: Vector2 = Vector2(turned.get_size())
	return turned.get_region(Rect2i(Vector2i((FLIP_LOWER_ART_PANEL.position * size).round()),
		Vector2i((FLIP_LOWER_ART_PANEL.size * size).round())))


## Whether [param token] is the lower face of [param token_card], a Scryfall card object of a
## flip token, as the Sorcerer Role is of Monster // Sorcerer.
static func is_lower_face(token_card: Dictionary, token: MmCardDefinition) -> bool:
	if token_card.get("layout", "") != "flip":
		return false
	# Array of Variants: parsed Scryfall JSON is open-ended until checked.
	var faces: Array = token_card.get("card_faces", []) as Array
	return faces.size() == 2 and faces[1] is Dictionary and (faces[1] as Dictionary).get("name", "") == _face_name(token)


## The flip tokens, by Scryfall ID, printed with each face's picture on the other face by
## accident, with what each is. Wilds of Eldraine's Wicked // Cursed shows the toad under a
## curse on its Wicked face and the witch at her cauldron on its Cursed face (engine ADR 0044).
const SWAPPED_PICTURES: Dictionary[String, String] = {
	"a9b7040e-cd24-42cc-b043-9af8c557da6a": "Wicked // Cursed, Wilds of Eldraine token 17",
}


## Whether [param token]'s picture is the one printed on the lower face of [param token_card],
## a Scryfall card object: its own face's, unless the printing swapped the two
## (SWAPPED_PICTURES), when it is the other face's.
static func takes_lower_picture(token_card: Dictionary, token: MmCardDefinition) -> bool:
	if token_card.get("layout", "") != "flip":
		return false
	return is_lower_face(token_card, token) != SWAPPED_PICTURES.has(str(token_card.get("id", "")))


## The address of the image [param token]'s art is cut from, in [param token_card], a
## Scryfall card object: the whole card's for a lower face's picture (see
## takes_lower_picture()), else the art crop.
static func image_url(token_card: Dictionary, token: MmCardDefinition) -> String:
	var uris: Dictionary = token_card.get("image_uris", {})
	return str(uris.get("png" if takes_lower_picture(token_card, token) else "art_crop", ""))


## The Scryfall search for [param token] by its own name, for a token no card makes, such as
## a Role only an Emblem makes: every token whose name holds the name it is printed under.
static func search_query(token: MmCardDefinition) -> String:
	return "t:token name:\"%s\"" % _face_name(token)


## Those of [param found], Scryfall card objects, that are the token named as [param token]
## is (see part_for()), in order.
static func named_as(found: Array, token: MmCardDefinition) -> Array:
	var named: Array = []
	# Array of Variants: parsed Scryfall JSON is open-ended until checked.
	for card: Variant in found:
		if card is Dictionary and _is_named(str((card as Dictionary).get("name", "")), token):
			named.append(card)
	return named


## The related part of [param printing], a Scryfall card object, that is the token named as
## [param token] is, less its word "Token" (CR 111.4); an empty Dictionary when it has none.
static func part_for(printing: Dictionary, token: MmCardDefinition) -> Dictionary:
	# Array of Variants: parsed Scryfall JSON is open-ended until checked.
	for part: Variant in printing.get("all_parts", []) as Array:
		if not part is Dictionary:
			continue
		var related: Dictionary = part
		if related.get("component", "") == "token" and _is_named(str(related.get("name", "")), token):
			return related
	return {}


## Whether [param scryfall_name] names [param token]: its name less "Token", or for a Role,
## either face of a flip token, since Scryfall prints Roles two to a card, each face named
## without "Role", as "Wicked // Cursed" for the Wicked Role and the Cursed Role.
static func _is_named(scryfall_name: String, token: MmCardDefinition) -> bool:
	if scryfall_name == token.name.trim_suffix(" Token"):
		return true
	return token.subtypes.has(AttachmentRules.ROLE) and scryfall_name.split(" // ").has(_face_name(token))


## The name [param token] is printed under: its name less "Token" (CR 111.4), and a Role's
## less "Role" too.
static func _face_name(token: MmCardDefinition) -> String:
	var printed: String = token.name.trim_suffix(" Token")
	return printed.trim_suffix(" Role") if token.subtypes.has(AttachmentRules.ROLE) else printed


## What [param effect] does once every "you may", "you may pay" and "if" around it is
## taken away, as Myrsmith's "you may pay {1}. If you do, create ...".
static func _offered(effect: MmEffect) -> MmEffect:
	var offered: MmEffect = effect
	while true:
		if offered is MayEffect:
			offered = (offered as MayEffect).effect
		elif offered is MayPayEffect:
			offered = (offered as MayPayEffect).effect
		elif offered is MayPayXEffect:
			offered = (offered as MayPayXEffect).effect
		elif offered is IfEffect:
			offered = (offered as IfEffect).effect
		else:
			return offered
	return offered
