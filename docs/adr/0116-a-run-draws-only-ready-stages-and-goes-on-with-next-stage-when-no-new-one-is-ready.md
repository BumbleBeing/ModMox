# A run draws only Ready Stages, and goes on with Next Stage when no new one is Ready

The demo ships with one finished Stage, Kitty Keep, and gains Stages with each update. Until now a run rolled each Tier's Stage among all the Stages of that Tier in colors not yet played (milestone 19), and Tiers 2 to 5 were filled by placeholder Stages that were never meant to be played by anyone but the developer. So a Stage is now **Ready** or not, and a run draws only Ready Stages. Kitty Keep alone is Ready in `demo-0.1.0`, the placeholders never are, and each update marks the Stages it finishes Ready, with nothing else to change.

**When the next Tier has no Ready Stage of a color not yet played, the Hero chooses.** After a Boss at Tiers 1 to 4, the Spoils' Continue asks "Coming Soon" / "Go on to the next stage, or end the run?". **Next Stage** draws evenly among every Ready Stage, of any Tier and any color, the one just beaten among them, and enters it at the run's next Tier. **End Run** ends the run as won, on Run Won with the Stages played so far. When a Ready Stage of an unplayed color is there, the roll goes on as before, with no question. After the fifth Boss the run is won as before.

**A run's Tier is the run's, not its Stage's.** A Stage drawn by Next Stage may be a Tier 1 Stage played at Tier 3. It brings its own Villains, and their decks are not made any stronger, but its Spoils, its Stores' and Workshops' stock, its Troves and its Dilemmas are rolled at the run's Tier, as the Tier Track and the Run Bar show it. So the run keeps its Tier itself, where it used to read it off the Stage being walked, and a color may now be played twice in one run.

**The answer is a choice in the Run Log** (ADR 0074), logged with its options, so a replay follows it as it follows a Node walked.

## Considered options

- **Placeholders copying each color's Tier 1 Stage whole**, so a run met each Tier 1 Stage once in rolled order (agreed in the demo's first design round, for five Tier 1 Stages). It needs five finished Stages, and the demo has one.
- **Repeating the Stage just beaten**, which the dialog's first words said ("Repeat the last stage"). The user chose the draw among every Ready Stage instead, which gives a run in a build with several Ready Stages more than the one it has just walked to go on to.
- **Ending the run after the last Ready Stage, with no choice.** The user wanted each playtester to choose: going on still plays Tiers 2 to 5, whose Spoils and shops' Rarity odds rise, on a fresh map each time.
