class_name ConvokeAction
extends MmAction
## While paying the mana of a spell with convoke (CR 702.51a, engine ADR 0113), tap the
## untapped creature [member object_id] to pay one mana of [member mana_type], a color it
## has, which pays what a unit of that color would: its symbol, a hybrid symbol with it, or
## {1}. MmMana.NO_TYPE, for a creature with no color, pays {1} only. Offered only in a
## PayManaDecision.

var object_id: int
## The color of mana the creature pays as, or MmMana.NO_TYPE for generic mana only.
var mana_type: int


func _init(creature_id: int, paid_as: int) -> void:
	object_id = creature_id
	mana_type = paid_as


func describe() -> String:
	if mana_type == MmMana.NO_TYPE:
		return "convoke with object %d for generic mana" % object_id
	return "convoke with object %d as %s" % [object_id, MmMana.Type.find_key(mana_type)]
