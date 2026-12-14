class_name AiDifficulty
extends Resource
## How hard the AI plays (glossary "AI Difficulty", A194): a global, game-side setting that
## only sets how much it searches. It never adds mistakes and never lets the AI cheat
## (ADR 0020). Saved as a .tres file so players can mod it; the shipped levels are in
## content/ai/. A Villain's AI Profile can scale the samples for itself (A195).
##
## Saved files leave out values equal to these defaults, so never change a default once
## difficulties exist; add a new setting instead. The defaults are Normal.

## Whether priority decisions are settled by Flat Monte Carlo. Without it the AI uses
## one-step simulation alone, as in milestone 11.
@export var uses_monte_carlo: bool = true
## How many re-dealt worlds each option is simulated in, one step ahead.
@export var one_step_samples: int = 1
## How many plays Flat Monte Carlo compares (A189).
@export var rollout_candidates: int = 4
## How many re-dealt worlds each candidate is rolled out in (A193).
@export var rollout_samples: int = 4
## Whether a priority decision that offers a combat trick or evasion is scored once the
## Game Turn is over, so what lasts only until end of turn counts for nothing by itself.
## Without it the board is scored as soon as the play has played out, as in milestone 11.
@export var judges_tricks_after_the_turn: bool = true
## The most activations a Repeat Plan may hold (glossary "Repeat Plan"). At 1 an ability is
## only ever weighed one activation at a time.
@export var repeat_plan_length: int = 8
## Whether a land play is weighed against holding the land: simulated one step ahead, and
## rolled out against passing when it scores worse, so the AI does not play a land into
## its own Ankh of Mishra at 1 life. Without it the AI plays a land whenever it can.
@export var weighs_land_plays: bool = true
## Whether a priority decision that offers a play creating an effect that lasts "until end
## of turn" is scored once the Game Turn is over too, whatever the play's Timing Tag, so
## Defiant Strike's +1/+0 beside its draw counts for nothing by itself. Only with
## judges_tricks_after_the_turn. A setting so that a Tournament can measure the AI without
## it (ADR 0020's addendum of 2026-12-06, ADR 0123).
@export var judges_until_end_of_turn_effects_after_the_turn: bool = true
## Whether one-step simulation scores a play at the same moment as passing: once the play
## has played out, its player passes until the step ends, as passing does. Without it a
## play was scored as soon as its player had priority again with an empty stack, and
## passing only after the next step's turn-based actions, such as the other player's draw.
## A setting so that a Tournament can measure the AI without it (ADR 0020's addendum of
## 2026-12-06, ADR 0123).
@export var scores_plays_after_the_step: bool = true
## Whether a gang block may hold as many blockers as it takes to kill the attacker, and is
## worth making whenever what it loses is worth less than the attacker, even if every blocker
## dies. Without it a gang block is a pair, one of which must survive. A setting so that a
## Tournament can measure the AI without it (ADR 0020's addendum of 2026-12-14, ADR 0123).
@export var gang_blocks_as_many_as_needed: bool = true
## Whether the Combat Oracle expects the other player to answer blocks with an activated
## ability of a permanent they control, as a creature's pump of itself, and judges each
## fight by the answer worst for the AI. Without it the fight is played with no activation at all,
## as CHEAP Agents play it. A setting so that a Tournament can measure the AI without it
## (ADR 0020's addendum of 2026-12-14, ADR 0123).
@export var expects_activations_in_combat: bool = true


## Normal's judgment without Rollouts: one-step simulation alone (ADR 0020's addendum of
## 2026-12-06).
static func easy() -> AiDifficulty:
	var difficulty: AiDifficulty = AiDifficulty.new()
	difficulty.uses_monte_carlo = false
	return difficulty


static func normal() -> AiDifficulty:
	return AiDifficulty.new()


static func hard() -> AiDifficulty:
	var difficulty: AiDifficulty = AiDifficulty.new()
	difficulty.rollout_samples = 12
	return difficulty


## [param samples] scaled by an AI Profile's [param percent], never below one (A195).
static func scaled(samples: int, percent: int) -> int:
	return maxi(samples * percent / 100, 1)
