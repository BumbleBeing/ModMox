# What each player sacrificing is already bound to lose is marked, and the choice carries it to the screen

Accursed Marauder says "each player sacrifices a nontoken creature", and the Mod Cataclysmic gives "each player chooses a creature they control, then sacrifices the rest" (engine ADR 0088's addenda "each player sacrificing" and "each player keeping one and sacrificing the rest"). Each player chooses in turn order from the active player, knowing the choices made before theirs (CR 101.4b), and then everything goes at once. Until now the Encounter Screen showed nothing of the earlier pick until everything was sacrificed, so the player choosing second chose blind.

A throwaway prototype, `prototypes/earlier_pick/`, showed it on a mock board, with Rankle, Master of Pranks as the Villain, in three situations:

- the Marauder's trigger, Rankle choosing first;
- Cataclysmic's keep, Rankle keeping first;
- Cataclysmic's keep, the Hero keeping first while Rankle thinks.

Each situation came as today's screen (0) and three variants:

- **A. What goes is marked:** a solid mark in the target color on everything the effect is bound to sacrifice, as game ADR 0120 marks what odd or even would exile.
- **B. The trigger's own mark:** the trigger's dashed Stack Mark, in its Stack Color, on the earlier pick, as a "you may" marks its target (game ADR 0060).
- **C. Picked, and said:** the white Glow of a pick on the earlier pick, and a line under the Info Panel's prompt, "Rankle, Master of Pranks chose Accursed Marauder to sacrifice."

The user chose A, with no line.

## What is marked

**What the effect is bound to sacrifice is marked in the target color**, solid, for as long as a choice of it is being made. That covers three things:

- what a player before chose to sacrifice;
- for a keep, the rest of what a player before kept;
- every match of a player with no choice, which goes unasked.

What a player keeps is not marked: only what goes.

**Pointing at a candidate marks what clicking it would sacrifice too.** For the Marauder that is the creature itself. For Cataclysmic's keep it is every other creature of the Hero's. With the cursor off the candidates, only what is bound is marked. This holds for any effect that sacrifices or keeps, an Edict that only the Hero sacrifices to included, where it is the creature pointed at.

**When the Hero chooses first, their own losses stay marked while the Villain thinks.** For a sacrifice that is their pick, and for a keep the rest beside what they kept.

**Nothing pauses before the sacrifice.** The prototype offered an optional step that showed the Villain's later choice marked before anything went. It was left out: everything goes at once as soon as the Villain has chosen, and the cards fly to the graveyards.

**The Pass Button is gray and blank while a sacrifice or keep for an effect is asked.** The click that makes the last pick answers at once (game ADR 0049), so there is nothing to confirm, and game ADR 0066 has the button gray and blank whenever that is so. Before, it read a dimmed "Tap 1", the words of a cost that taps.

There are no new words.

## Why A

A reads the same in every situation: whatever is marked goes. It uses the meaning ADR 0120 gave the solid target-colored mark, "this would go".

B marks the pick. For a sacrifice, the pick is what goes. For a keep, the pick is what stays. So the same mark would mean opposite things on the same screen. The dashed Stack Mark also already means "what this entry targets", and the earlier pick is not a target.

C puts the white Glow on another player's card, where the Hero would read it as their own pick. Its line adds words to the Info Panel for something the board already shows.

## How it reaches the screen

The screen never works out "the rest" itself (game ADR 0021). The engine hands it what is bound:

- **`ChoosePermanentsDecision.bound_ids`** lists what the effect will sacrifice whatever this player picks, in ID order. `SacrificeEffect` and `SacrificeTheRestEffect` fill it when they ask. For the first player with a choice, it holds what the players with no choice lose. For the second, asked through `decision_once_answered()`, it also holds what the first chose, or the rest of what the first kept. It never holds the asking player's own candidates. A one-player edict's list is empty.
- **`ChoosePermanentsDecision.sacrificed_with(picked)`** answers what this player would sacrifice were `picked` their answer: what is picked for `SACRIFICE`, and every other candidate for `KEEP`. The screen asks it about the candidate under the cursor, through `CardPicks.sacrificed_by_picking()`. The meaning of `KEEP`, "the others go", is written once, beside `Purpose`, rather than again in ui/.
- **`EncounterSnapshot.bound_to_sacrifice`** is a copy of `bound_ids`, which the presenter takes from the choice being asked, whoever's it is. The snapshot's `decision` is the Hero's alone. Without this field, the Hero's losses could not be shown while the Villain thinks.

Everything in the list is known to both players: what was chosen before (CR 101.4b), and what goes unasked. It never includes what the Villain is still choosing.

The screen marks the list with the marks a choice keeps up while it is asked (`_mark_asked_targets()`). It finds the candidate under the cursor each frame from where faces are drawn, as the Tap Preview does.

Rejected shapes:

- **The screen working out the rest** from the decision's candidates and the board. That is game logic in ui/, and a second rule that could come to disagree with the engine's.
- **A table of what each candidate would sacrifice**, as `ChooseOddOrEvenDecision.reached` lists what each answer would exile (engine ADR 0119). Odd or even has two answers, and the procedure works them out. Here every candidate is an answer, and the decision already knows what its own purpose does with one.
- **The Villain's whole decision on the snapshot.** The screen reads a decision as something to answer and draws clicks for it. Only the list is wanted.
