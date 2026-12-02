extends GutTest
## The cards of the opening-hand overlay are dealt from the library, go back to it, and
## ease to wherever a redraw puts them.

const LIBRARY: Vector2 = Vector2(1500, 500)
const FRAME: float = 0.01

var _motion: OpeningMotion


func before_each() -> void:
	_motion = OpeningMotion.new()
	_motion.seconds = 0.3
	_motion.gap_seconds = 0.06


func test_a_new_hand_starts_at_the_library_face_down_and_ends_in_its_row_face_up() -> void:
	_motion.show_cards(_row([1, 2, 3]), _library(), true)

	for object_id: int in [1, 2, 3]:
		assert_true(_motion.pose_of(object_id).is_at(_library()), "Card %d starts at the library." % object_id)
		assert_eq(_motion.face_of(object_id), 0.0)
	_wait(0.3 + 0.06 * 2 + 0.02)

	for object_id: int in [1, 2, 3]:
		assert_true(_motion.pose_of(object_id).is_at(_place(object_id)))
		assert_eq(_motion.face_of(object_id), 1.0)
	assert_false(_motion.is_moving())


func _wait(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_motion.advance(FRAME)


func _library() -> FacePose:
	return FacePose.of(LIBRARY, 150.0, 0.0)


func _place(slot: int) -> FacePose:
	return FacePose.of(Vector2(200.0 * slot, 700.0), 350.0, 0.06 * (slot - 2))


## Cards [param ids] in a row, the first in the first slot.
func _row(ids: Array) -> Dictionary[int, FacePose]:
	var row: Dictionary[int, FacePose] = {}
	for index: int in ids.size():
		row[ids[index] as int] = _place(index + 1)
	return row
