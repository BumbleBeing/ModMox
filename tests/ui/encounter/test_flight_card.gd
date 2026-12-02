extends GutTest
## The Flight Card: a card drawn in the air, as what it was where it left and as what it is
## where it lands (13d-2).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_it_takes_no_clicks() -> void:
	var card: FlightCard = _card(FlightCard.Kind.CARD, _look(), FlightCard.Kind.FIELD, _look())

	assert_eq(card.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(card.leaving_face().mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(card.landing_face().mouse_filter, Control.MOUSE_FILTER_IGNORE)


func _card(from_kind: FlightCard.Kind, from_look: CardLook, to_kind: FlightCard.Kind, to_look: CardLook) -> FlightCard:
	var card: FlightCard = FlightCard.new(from_kind, from_look, to_kind, to_look)
	add_child_autofree(card)
	return card


func _look() -> CardLook:
	return CardLook.of_characteristics(MmCharacteristics.printed(Scenario.creature("Bear", 2, 2, [], Scenario.mana_cost(0))))
