extends GutTest
## The Odds Bar (game ADR 0129): what a Choice may bring, worked out before it is made, so that
## what it shows is what the Choice does. One part for each way the Choice may fall, in order,
## with its odds; the gold it gives or takes grown with the Tier; like Consequences counted as
## one; and each part tinted by what it brings.

const Sample := preload("res://tests/support/dilemma_sample.gd")


## A Choice with one fall is one part, its odds not shown.
func test_a_choice_that_can_fall_only_one_way_is_one_part() -> void:
	var parts: Array[OddsBar.Part] = OddsBar.parts_of(Sample.choice("Take it", [Sample.gold(20)]), 1)
	assert_eq(parts.size(), 1)
	assert_eq(parts[0].odds, 100)
	assert_false(parts[0].shows_odds)


## A Choice left to chance has a part for each fall, in its order, each showing its odds.
func test_a_choice_left_to_chance_has_a_part_for_each_fall() -> void:
	var choice: DilemmaChoice = Sample.chance("Dig", [
		Sample.fall(40, [Sample.item_gained()]),
		Sample.fall(30, [Sample.gold(35)]),
		Sample.fall(30, [Sample.next_encounter(Sample.more_life(-5))]),
	])
	var parts: Array[OddsBar.Part] = OddsBar.parts_of(choice, 1)
	assert_eq(parts.map(func(part: OddsBar.Part) -> int: return part.odds), [40, 30, 30])
	assert_true(parts.all(func(part: OddsBar.Part) -> bool: return part.shows_odds))
	assert_eq(parts[0].tone, OddsBar.Tone.GOOD)
	assert_eq(parts[2].tone, OddsBar.Tone.BAD)


## The gold a Choice gives or takes is shown grown with the Tier, as it is paid.
func test_gold_is_grown_with_the_tier() -> void:
	var parts: Array[OddsBar.Part] = OddsBar.parts_of(Sample.choice("Pay", [Sample.gold(-25)]), 3)
	assert_eq(parts[0].chips[0].amount, -SpoilsRoll.grown_gold(25, 3))


## Two cards lost at random are one chip counting two.
func test_like_consequences_are_counted_as_one() -> void:
	var parts: Array[OddsBar.Part] = OddsBar.parts_of(
		Sample.choice("Chase it off", [Sample.card_lost(), Sample.card_lost()]), 1)
	assert_eq(parts[0].chips.size(), 1)
	assert_eq(parts[0].chips[0].amount, -2)


## A fall that brings nothing still has its part, holding one chip for nothing; one that gains
## and loses is mixed, and one that fights is a fight.
func test_each_part_is_tinted_by_what_it_brings() -> void:
	var choice: DilemmaChoice = Sample.chance("Gamble", [
		Sample.fall(50),
		Sample.fall(25, [Sample.gold(10), Sample.hearts(-1)]),
		Sample.fall(25, [Sample.gold(10), Sample.fight(Villain.new())]),
	])
	var parts: Array[OddsBar.Part] = OddsBar.parts_of(choice, 1)
	assert_eq(parts[0].chips.size(), 1)
	assert_eq(parts[0].chips[0].look, OddsBar.Look.NOTHING)
	assert_eq(parts[0].tone, OddsBar.Tone.NEUTRAL)
	assert_eq(parts[1].tone, OddsBar.Tone.MIXED)
	assert_eq(parts[2].tone, OddsBar.Tone.FIGHT)
