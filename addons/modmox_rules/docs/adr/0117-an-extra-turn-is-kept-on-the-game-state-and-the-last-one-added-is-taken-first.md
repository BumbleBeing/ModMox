# An extra turn is kept on the game state, and the last one added is taken first

Time Walk says "Take an extra turn after this one." It is the first card that changes who takes the next turn. Until now the next turn was always the other player's.

**"[players] take(s) an extra turn after this one" is `TakeExtraTurnEffect`**, with a Selection of the players who take one (ADR 0014). Time Walk's is `YouSelection`. Each selected player gets an `ExtraTurnAddedEvent`. When several get one at once, the events go in APNAP order: the active player's first, then the other player's (CR 500.7, 101.4).

**The game state keeps the extra turns still to come**, as a list of player IDs in the order they were added (`MmGameState.add_extra_turn()`, `next_extra_turn_player_id()`). CR 500.7 adds each one directly after the current turn, so the one added last is taken first. A copy of the state copies the list, and the fingerprint includes it, so undo, Simulation Copies and replays keep the turns to come.

**`TurnProcedure` takes the next extra turn before the other player's.** As a turn starts, it begins the extra turn added last if there is one, and otherwise the other player's turn as before. The `TurnStartedEvent` says whether it is an extra turn (`is_extra_turn`), and applying it takes that turn off the list. An extra turn is a whole turn: it has every step, a draw step included, and it counts toward the Game Turn and the player's own Turn Number like any other.

A count of extra turns for each player was rejected, because the order of turns depends on when each was added, not on whose they are.

**"Until the end of your next turn" now waits for that turn** (ADR 0100's addendum). Your next turn may be an extra one, which no Game Turn counted ahead of time can know.

**The Agent needs nothing new.** A rollout plays on through the rest of this Game Turn and the next one, and after Time Walk the next one is the caster's own: another untap, draw and attack, which the Board Evaluator scores. Its Timing Tag is NONE.

`AbilityText` says "take an extra turn after this one", or "[players] takes an extra turn after this one" for any players but you.

Left out until a card needs them (ADR 0001): an extra turn added anywhere but directly after this one, skipped turns, and extra combat or main phases.
