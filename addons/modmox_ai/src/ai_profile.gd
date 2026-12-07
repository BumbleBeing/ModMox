class_name AiProfile
extends Resource
## An AI Agent's temperament (glossary "AI Profile"): the settings that make one Villain
## play differently from another. Saved as a .tres file, so players can mod it. Difficulty
## comes from a Villain's deck, the global AI Difficulty and [member search_budget_percent];
## never from cheating (ADR 0020).
##
## Saved files leave out values equal to these defaults, so a Villain's profile keeps only its
## deliberate differences and follows the defaults in everything else. A default changes only
## through a Calibration the user accepts (ADR 0123). Every setting a Calibration tunes declares
## its range with @export_range: a weight from a quarter of its first default to four times it,
## so it stays a whole number and keeps its sign, and a percentage from 0 to 100.

## Whether it plays first when it chooses (roadmap milestone 11).
@export var prefers_to_play_first: bool = true
## The fewest and most lands a hand may hold and still be kept.
@export var mulligan_min_lands: int = 2
@export var mulligan_max_lands: int = 5
## It always keeps once keeping would leave this many cards or fewer.
@export var always_keeps_at: int = 5
## The share of a hand that should be lands, in percent, when choosing what to put on the
## bottom or discard.
@export var land_share_percent: int = 42
## The chance, in percent, that it attacks into an even trade it would otherwise avoid.
@export_range(0, 100) var chance_to_attack_into_trade: int = 0
## Whether it attacks when the race is even or slightly behind.
@export var plays_aggressively: bool = false
## Its life is in danger once it would be at or below this after combat.
@export_range(1, 16) var life_danger_threshold: int = 4

@export_group("Board Evaluator")
## What the Board Evaluator counts each point of life as worth.
@export_range(1, 8) var life_value: int = 2
## A land on the battlefield.
@export_range(2, 32) var land_value: int = 8
## A card in hand: this much, plus [member hand_mana_value_bonus] for each point of a nonland
## card's mana value (A179).
@export_range(1, 20) var hand_card_value: int = 5
@export_range(2, 40) var hand_mana_value_bonus: int = 10
## A creature that cannot attack yet is worth this share of its value, in percent.
@export_range(0, 100) var summoning_sick_percent: int = 90
## A creature: this much, plus [member creature_damage_value] for each point of the combat
## damage it assigns, [member creature_toughness_value] for each point of toughness and
## [member creature_mana_value_bonus] for each point of mana value, and its keywords' bonuses.
## It also weighs creatures in combat and in choosing targets.
@export_range(20, 320) var creature_base_value: int = 80
@export_range(3, 60) var creature_damage_value: int = 15
@export_range(2, 40) var creature_toughness_value: int = 10
@export_range(1, 20) var creature_mana_value_bonus: int = 5
## A noncreature permanent that is not a land: this much, plus
## [member noncreature_mana_value_bonus] for each point of its mana value.
@export_range(12, 200) var noncreature_value: int = 50
@export_range(7, 120) var noncreature_mana_value_bonus: int = 30
## A noncreature token used up by its own abilities, as a Treasure, a Clue or a Map is: one
## payoff and gone, and no card was spent on it, so it is worth about what a card of mana value
## 1 is in hand rather than a noncreature permanent card. Worth a noncreature permanent, the
## Agent would not trade one for a +1/+1 counter and a card, as Selfcraft Mechan offers.
@export_range(3, 60) var used_up_token_value: int = 15

@export_subgroup("Keywords")
## What a creature's keywords add to its worth, a keyword it has twice counted once; "per
## damage" is for each point of the combat damage it assigns.
@export_range(2, 40) var flying_bonus_per_damage: int = 10
@export_range(6, 100) var deathtouch_bonus: int = 25
@export_range(2, 40) var lifelink_bonus: int = 10
@export_range(2, 40) var lifelink_bonus_per_damage: int = 10
@export_range(2, 40) var double_strike_bonus: int = 10
@export_range(3, 60) var double_strike_bonus_per_damage: int = 15
@export_range(2, 40) var first_strike_bonus: int = 10
@export_range(1, 20) var first_strike_bonus_per_damage: int = 5
@export_range(1, 20) var vigilance_bonus_per_damage_and_toughness: int = 5
@export_range(1, 20) var trample_bonus_per_damage_over_one: int = 5
## Menace, skulk, and "can't be blocked" by some creatures or by more than one.
@export_range(1, 20) var evasion_bonus_per_damage: int = 5
## "Can't be blocked."
@export_range(3, 60) var unblockable_bonus_per_damage: int = 15
@export_range(17, 280) var indestructible_bonus: int = 70
@export_range(5, 80) var protection_bonus: int = 20
## What defender or "can't attack" takes off a creature's worth: either way it never attacks
## (CR 702.3b, 508.1a).
@export_range(10, 160) var defender_cost: int = 40
@export_range(2, 36) var defender_cost_per_damage: int = 9
## What "can't block" takes off for each point of toughness: it never stands in the way of an
## attack.
@export_range(1, 20) var cant_block_cost_per_toughness: int = 5
## What "can block only" some creatures takes off for each point of toughness: it stands in the
## way of only some attacks.
@export_range(1, 8) var can_block_only_cost_per_toughness: int = 2
## An activated ability that is not a keyword.
@export_range(2, 40) var activated_ability_bonus: int = 10

@export_group("")
## A decision slower than this, in milliseconds, is reported as a warning. Never changes
## the answer (A159).
@export var slow_decision_warning_ms: int = 1000
## This Villain's search budget, in percent of the global AI Difficulty's samples, so a
## boss can think harder than the rest (A195).
@export var search_budget_percent: int = 100
## Flat Monte Carlo keeps the one-step pick unless another play beats it by this many
## Board Evaluator points per sample (A192).
@export var rollout_switch_margin: int = 10


## The settings a Calibration tunes and the range each declares, by name (ADR 0123). Whether it
## plays aggressively, a yes or no, is tuned apart from these.
static func calibrated_ranges() -> Dictionary[String, Vector2i]:
	var ranges: Dictionary[String, Vector2i] = {}
	for property: Dictionary in AiProfile.new().get_property_list():
		if property["hint"] == PROPERTY_HINT_RANGE and property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var bounds: PackedStringArray = str(property["hint_string"]).split(",")
			ranges[str(property["name"])] = Vector2i(bounds[0].to_int(), bounds[1].to_int())
	return ranges
