class_name Reminders
extends RefCounted
## The Reminder for each keyword a card has (13h, ADR 0033). Card Faces leave reminder text
## off (ADR 0023); the Inspector lists these instead. A new keyword gets its sentence here
## in the same change as its Keyword Icon: a test fails for an icon with no Reminder.

## What each keyword means, by the file name of its Keyword Icon. No mana or tap symbols:
## these are drawn by plain labels.
const TEXTS: Dictionary[String, String] = {
	"flying": "It can be blocked only by creatures with flying or reach.",
	"reach": "It can block creatures with flying.",
	"vigilance": "Attacking doesn't cause it to tap.",
	"haste": "It can attack and tap for a cost the turn it comes under your control.",
	"deathtouch": "Any amount of damage it deals to a creature is enough to destroy that creature.",
	"lifelink": "Damage it deals also causes you to gain that much life.",
	"defender": "It can't attack.",
	"first_strike": "It deals combat damage before creatures without first strike.",
	"double_strike": "It deals both first-strike and regular combat damage.",
	"trample": "It can deal excess combat damage to the player it is attacking.",
	"menace": "It can't be blocked except by two or more creatures.",
	"skulk": "It can't be blocked by creatures with greater power.",
	"indestructible": "Damage and effects that say \"destroy\" don't destroy it.",
	"protection": "It can't be blocked, targeted, dealt damage, enchanted or equipped by anything of that kind.",
	"equip": "Pay its cost to attach it to target creature you control. Equip only as a sorcery.",
	"flashback": "You may cast this card from your graveyard for its flashback cost. Then exile it.",
	"unearth": "Return this card from your graveyard to the battlefield. It gains haste. Exile it at the beginning of the next end step or if it would leave the battlefield. Unearth only as a sorcery.",
	"escape": "You may cast this card from your graveyard for its escape cost.",
	"ward": "Whenever it becomes the target of a spell or ability an opponent controls, counter that unless its controller pays the ward cost.",
	"hexproof": "It can't be the target of spells or abilities your opponents control.",
}


## What each keyword with a Reminder and no Keyword Chip means, by the user's choice
## (engine ADR 0089, and mentor's, fabricate's, devoid's, storm's, modular's and overload's,
## engine ADR 0126): listed after those with chips, with no icon.
const WITHOUT_CHIPS: Dictionary[String, String] = {
	"Bestow": "You may cast this card as an Aura for its bestow cost. It becomes a creature again if it's not attached.",
	"Mentor": "Whenever this creature attacks, put a +1/+1 counter on target attacking creature with lesser power.",
	"Fabricate": "When this creature enters, put that many +1/+1 counters on it or create that many 1/1 colorless Servo artifact creature tokens.",
	"Devoid": "This card has no color.",
	"Storm": "When you cast this spell, copy it for each spell cast before it this turn. You may choose new targets for the copies.",
	"Modular": "This creature enters with that many +1/+1 counters on it. When it dies, you may put its +1/+1 counters on target artifact creature.",
	"Overload": "You may cast this spell for its overload cost. If you do, change \"target\" in its text to \"each.\"",
}


## One Reminder for each keyword among [param abilities], in the order of their Keyword
## Chips (A222), a keyword it has twice once, then one for each keyword it has with no chip.
static func of(abilities: Array[MmAbility]) -> Array[Reminder]:
	var reminders: Array[Reminder] = []
	for chip: KeywordChip in KeywordChips.chips_for(abilities, KeywordChips.Place.ANYWHERE):
		if not TEXTS.has(chip.icon):
			continue
		var reminder: Reminder = Reminder.new()
		reminder.icon = chip.icon
		reminder.keyword = _keyword(chip, abilities)
		reminder.text = TEXTS[chip.icon]
		reminders.append(reminder)
	for keyword: String in _keywords_without_chips(abilities):
		var chipless: Reminder = Reminder.new()
		chipless.keyword = keyword
		chipless.text = WITHOUT_CHIPS[keyword]
		reminders.append(chipless)
	return reminders


## The keywords of WITHOUT_CHIPS among [param abilities], each once, in their order.
static func _keywords_without_chips(abilities: Array[MmAbility]) -> Array[String]:
	var found: Array[String] = []
	for ability: MmAbility in abilities:
		if ability is BestowAbility and not found.has("Bestow"):
			found.append("Bestow")
		elif ability is MentorAbility and not found.has("Mentor"):
			found.append("Mentor")
		elif ability is FabricateAbility and not found.has("Fabricate"):
			found.append("Fabricate")
		elif ability is DevoidAbility and not found.has("Devoid"):
			found.append("Devoid")
		elif ability is StormAbility and not found.has("Storm"):
			found.append("Storm")
		elif ability is ModularAbility and not found.has("Modular"):
			found.append("Modular")
		elif ability is OverloadAbility and not found.has("Overload"):
			found.append("Overload")
	return found


## The keyword [param chip] stands for, in the card's own words.
static func _keyword(chip: KeywordChip, abilities: Array[MmAbility]) -> String:
	for ability: MmAbility in abilities:
		var chips: Array[KeywordChip] = KeywordChips.chips_for([ability] as Array[MmAbility], KeywordChips.Place.ANYWHERE)
		if chips.size() == 1 and chips[0].icon == chip.icon and chips[0].has_protection_color == chip.has_protection_color \
				and chips[0].protection_color == chip.protection_color:
			# Its cost may hold a mana symbol, which a plain label cannot draw.
			if ability is EquipAbility:
				return "Equip"
			if ability is FlashbackAbility:
				return "Flashback"
			if ability is UnearthAbility:
				return "Unearth"
			if ability is EscapeAbility:
				return "Escape"
			if ability is WardAbility:
				return "Ward"
			return AbilityText.of_ability(ability, "it").trim_suffix(".")
	return chip.icon.capitalize()
