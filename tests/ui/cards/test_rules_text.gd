extends GutTest
## Rules text wraps, draws {X} symbols inline, shrinks to a smallest size, and past that
## scrolls (A236). Card Faces leave reminder text off, except on basic lands.

const SHORT: String = "Target creature gets +3/+3 until end of turn."
const WORDY: String = "Flying, first strike, vigilance\nWhen this creature enters, draw two cards, then discard a card.\n{T}: This creature deals 1 damage to any target.\n{1}{U}, {T}: Tap target creature. It doesn't untap during its controller's next untap step.\nAt the beginning of your upkeep, you gain 1 life for each card in your hand.\nWhenever another creature you control dies, put it on top of its owner's library."


func test_reminder_text_is_left_off_a_card_face() -> void:
	var look: CardLook = CardLook.new()
	look.rules_text = "First strike (This creature deals combat damage first.)\nProtection from white (This can't be blocked by white.)"

	assert_eq(look.printed_rules_text(), "First strike\nProtection from white")
