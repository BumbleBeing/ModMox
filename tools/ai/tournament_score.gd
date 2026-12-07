class_name TournamentScore
extends RefCounted
## What a Tournament scores one encounter for one contender (ADR 0123): a win is 1 and its
## Speed Bonus, a loss as much below nothing, a draw nothing. Zero-sum, so the game between two
## weight sets has a Nash Mixture that is a minimax solution, and a Seed Pair two contenders
## play alike scores exactly nothing.

## The Speed Bonus of a win on [constant FASTEST_GAME_TURN] or sooner.
const SPEED_BONUS: float = 0.25
const FASTEST_GAME_TURN: int = 8
## A win on this Game Turn or later earns no Speed Bonus.
const SLOWEST_GAME_TURN: int = 30


## The Speed Bonus of a win on [param game_turn] (glossary "Speed Bonus"): a quarter of a win
## on Game Turn 8 or sooner, falling evenly to nothing on Game Turn 30.
static func speed_bonus(game_turn: int) -> float:
	var share: float = float(SLOWEST_GAME_TURN - game_turn) / float(SLOWEST_GAME_TURN - FASTEST_GAME_TURN)
	return SPEED_BONUS * clampf(share, 0.0, 1.0)


## The score of an encounter won by [param winner] (a contender, or [constant Tournament.NOBODY]
## for a draw) on [param game_turn], for [param contender].
static func of_encounter(winner: int, contender: int, game_turn: int) -> float:
	if winner == Tournament.NOBODY:
		return 0.0
	var win: float = 1.0 + speed_bonus(game_turn)
	return win if winner == contender else -win
