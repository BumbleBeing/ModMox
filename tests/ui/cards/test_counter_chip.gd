extends GutTest
## The Counter Chip: a shaded bead in the top left corner of a permanent's art, green and
## reading "+2" for +1/+1 counters, violet and reading "-2" for -1/-1 counters.

const ART: Rect2 = Rect2(10, 30, 120, 90)
const BOX: Rect2 = Rect2(100, 200, 80, 40)
const PLUS := MmCounter.Kind.PLUS_ONE_PLUS_ONE
const MINUS := MmCounter.Kind.MINUS_ONE_MINUS_ONE


func test_it_reads_the_number_of_counters_with_their_sign() -> void:
	assert_eq(CounterChip.label_of(PLUS, 1), "+1")
	assert_eq(CounterChip.label_of(PLUS, 12), "+12")
	assert_eq(CounterChip.label_of(MINUS, 3), "-3")
