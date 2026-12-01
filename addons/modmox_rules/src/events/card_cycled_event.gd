class_name CardCycledEvent
extends MmEvent
## A player cycled a card (CR 702.29c): they discarded it to pay a cycling cost, as "When you
## cycle this card" asks (CycledTrigger, engine ADR 0059's addendum). It follows the discard,
## so [member card_object_id] is the card in the graveyard. Changes nothing itself.

var player_id: int
## The card cycled, as the new object it became in its owner's graveyard (ADR 0008).
var card_object_id: int


func _init(cycling_player_id: int, cycled_object_id: int) -> void:
	player_id = cycling_player_id
	card_object_id = cycled_object_id


func apply(_state: MmGameState) -> void:
	pass


func describe() -> String:
	return "CYCLED: player %d cycles object %d" % [player_id, card_object_id]
