class_name AttachedEvent
extends MmEvent
## A permanent becomes attached to another (CR 701.3a). One that was attached to something
## else is no longer attached to that (CR 701.3c). It receives a new timestamp as it does
## (CR 613.7e, engine ADR 0018's addendum on attaching).

var object_id: int
var to_object_id: int


func _init(attachment_id: int, attached_to_id: int) -> void:
	object_id = attachment_id
	to_object_id = attached_to_id


func apply(state: MmGameState) -> void:
	var attachment: MmGameObject = state.object(object_id)
	attachment.attach_to(to_object_id)
	# Not in attach_to(): an Aura or token that enters attached is a new object, whose ID is
	# already the timestamp it gets for entering and becoming attached at once.
	attachment.receive_timestamp(state.next_timestamp())


func describe() -> String:
	return "ATTACHED: object %d to object %d" % [object_id, to_object_id]
