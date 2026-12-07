extends GutTest
## H4: the Nash Mixture of a Calibration Pool (ADR 0123) is the blend of its members that no
## single member beats.

const THIRD: float = 1.0 / 3.0


func test_rock_paper_scissors_is_a_third_each() -> void:
	var rock_paper_scissors: Array[PackedFloat64Array] = [
		PackedFloat64Array([0.0, -1.0, 1.0]),
		PackedFloat64Array([1.0, 0.0, -1.0]),
		PackedFloat64Array([-1.0, 1.0, 0.0])]

	_assert_chances(NashMixture.of(rock_paper_scissors), [THIRD, THIRD, THIRD])


func test_a_dominated_member_gets_nothing() -> void:
	var beaten_by_all: Array[PackedFloat64Array] = [
		PackedFloat64Array([0.0, -1.0, 1.0, 0.5]),
		PackedFloat64Array([1.0, 0.0, -1.0, 0.5]),
		PackedFloat64Array([-1.0, 1.0, 0.0, 0.5]),
		PackedFloat64Array([-0.5, -0.5, -0.5, 0.0])]
	var two: Array[PackedFloat64Array] = [PackedFloat64Array([0.0, 0.2]), PackedFloat64Array([-0.2, 0.0])]

	_assert_chances(NashMixture.of(beaten_by_all), [THIRD, THIRD, THIRD, 0.0])
	_assert_chances(NashMixture.of(two), [1.0, 0.0])


func test_a_lone_member_gets_everything() -> void:
	var lone: Array[PackedFloat64Array] = [PackedFloat64Array([0.0])]

	_assert_chances(NashMixture.of(lone), [1.0])


func test_no_member_beats_the_mixture_and_the_best_against_it_is_offered() -> void:
	var table: Array[PackedFloat64Array] = [
		PackedFloat64Array([0.0, 0.1, -0.2]),
		PackedFloat64Array([-0.1, 0.0, 0.3]),
		PackedFloat64Array([0.2, -0.3, 0.0])]
	var mixture: PackedFloat64Array = NashMixture.of(table)

	for member: int in table.size():
		assert_lt(NashMixture.score_against(table, member, mixture), 1e-9, "Member %d does not beat it." % member)
	assert_gt(mixture[NashMixture.best_against(table, mixture)], 0.0, "The member offered is one the mixture plays.")


func _assert_chances(chances: PackedFloat64Array, expected: Array[float]) -> void:
	assert_eq(chances.size(), expected.size())
	for index: int in mini(chances.size(), expected.size()):
		assert_almost_eq(chances[index], expected[index], 1e-9, "Member %d." % index)
