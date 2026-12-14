extends GutTest
## A Keyword Chip shows its keyword's Keyword Icon: a 16 × 16 pixel picture in white and one
## gray, drawn unsmoothed. A chip with no icon, and the "+N" chip, show letters instead.

const ALPHA: String = "res://content/cards/alpha/%s.card"
const KEYWORDS: Array[String] = [
	"flying", "reach", "vigilance", "haste", "deathtouch", "lifelink", "defender",
	"first_strike", "double_strike", "trample", "menace", "skulk", "indestructible", "protection", "equip", "flashback",
	"unearth", "escape", "ward", "hexproof",
]
const WHITE: Color = Color(1, 1, 1, 1)
const GRAY: Color = Color("#9aa3b5")


func test_every_keyword_has_an_icon() -> void:
	var abilities: Array[MmAbility] = [
		FlyingAbility.new(), ReachAbility.new(), VigilanceAbility.new(), HasteAbility.new(),
		DeathtouchAbility.new(), LifelinkAbility.new(), DefenderAbility.new(),
		FirstStrikeAbility.new(), DoubleStrikeAbility.new(), TrampleAbility.new(), MenaceAbility.new(),
		SkulkAbility.new(), IndestructibleAbility.new(),
		ProtectionAbility.new(), EquipAbility.new(), FlashbackAbility.new(), UnearthAbility.new(), EscapeAbility.new(),
		WardAbility.new(), HexproofAbility.new(),
	]

	var chips: Array[KeywordChip] = KeywordChips.chips_for(abilities, KeywordChips.Place.ANYWHERE)

	var icons: Array[String] = []
	for chip: KeywordChip in chips:
		icons.append(chip.icon)
		assert_not_null(KeywordChips.icon_texture(chip), "%s has an icon file." % chip.icon)
	assert_eq(icons, KEYWORDS)
