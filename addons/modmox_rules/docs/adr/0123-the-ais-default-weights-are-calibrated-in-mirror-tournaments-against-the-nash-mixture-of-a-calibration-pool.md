# The AI's default weights are calibrated in Mirror Tournaments against the Nash Mixture of a Calibration Pool

ADR 0020's tuning pass (A199) changed four AI Profile settings one at a time and found nothing. Each scored between 48% and 50.5%, and at most 6 of 100 Seed Pairs played out differently. In 85 of the 100, each contender won once, so the deck matchup and the seat decided most encounters. Most of what the Board Evaluator thinks things are worth was out of reach anyway: only `hand_card_value`, `hand_mana_value_bonus` and `summoning_sick_percent` were settings, and the rest were constants. The demo's update "Calibrating the AI" (agreed 2026-12-06) replaces hand-tuning with a Calibration.

**What is tuned.** The Board Evaluator's constants become AI Profile settings:

- life;
- a land;
- the creature formula: its base, damage, toughness and mana value;
- each keyword's bonus;
- a noncreature permanent;
- a used-up token.

The three combat settings are tuned with them: `chance_to_attack_into_trade`, `plays_aggressively` and `life_danger_threshold`. The mulligan settings, playing first, `rollout_switch_margin` and `search_budget_percent` stay out, since they are not point weights. A keyword that no deck in the pool has cannot be measured, so it keeps its value. Every tuned setting declares its range in the AI Profile. A weight stays a whole number and keeps its sign, and a percentage stays within 0 and 100. The creature formula also drives the attack and block planners and targeting, so a Calibration reaches combat.

**One global set.** A Calibration finds the AI Profile's defaults, which every Villain plays. Godot leaves defaults out of a saved resource, so a Villain's own AI Profile is saved with only the values that differ from them. It keeps its deliberate temperament and follows each Calibration in everything else. The profile's old rule, never to change a default once profiles exist, becomes this: a default changes only through a Calibration the user accepts. `EncounterRequest.villain_agent()` now hands the Villain its AI Profile, which it never did before. Tuning a set per deck was rejected: it would cost nine to twelve times as much, and each set would be fitted to only a few hundred games.

**Mirror Tournaments at Easy.** Each Seed Pair plays one deck on both sides, so the deck matchup cannot decide it. The seeds cycle evenly through the 12 decks in `content/decks/`. A Calibration records its deck list, and a deck added later joins only the next Calibration. The search plays at Easy, the difficulty runs play. On these decks an encounter at Easy takes about 23 seconds of one core, three times the soak's three decks, because Kitty Keep's games run longer and its boards are more crowded. If runs move to Normal, a Calibration is run again there.

**Scoring and the Speed Bonus.** A win scores 1 plus its Speed Bonus, which is ¼ on Game Turn 8 or sooner and falls evenly to nothing on Game Turn 30 or later. The loser scores as much below nothing, and a draw scores nothing. That has two effects:

- The game between two weight sets stays zero-sum, so its Nash Mixture is a minimax solution.
- A Seed Pair that two contenders play alike scores exactly nothing and adds no noise.

A bonus for the winner alone was rejected because the game would no longer be zero-sum. The Speed Bonus belongs to the Tournament alone: the Board Evaluator still values every win at 1,000,000, however soon it comes.

**Deciding by SPRT on Seed Pairs.** A Tournament plays Seed Pairs until a sequential probability ratio test on each Seed Pair's score decides between "no gain" and "a gain of 0.06 a game", which is about 53 wins in 100 at even speed. Each error rate is 5%. A test that reaches 4,000 Seed Pairs undecided is inconclusive and counts as rejected. A test of "no loss" uses the same margin the other way. Tournaments no longer play a fixed number of seeds with a Wilson interval on single encounters, because that treated a Seed Pair's two encounters as independent when most of them split. A Tournament plays either Mirror or cross-deck pairings, and its `--trial=` still lets the user try a hand-picked change, of an AI Profile or an AI Difficulty setting, so a fix kept behind a setting can be measured against the AI without it.

**The Calibration Pool and its Nash Mixture.** The pool begins with the defaults. Every member plays every other, and the table of their scores is solved for the Nash Mixture: the blend of members that no single member beats. Challengers come from SPSA:

1. Each step nudges every weight at once, each by a random plus or minus.
2. The set nudged up plays the set nudged down.
3. Every weight moves toward the side that won.

So every encounter informs every weight. After a stretch of steps, the resulting set is a challenger. It joins the pool only if a Tournament against the Nash Mixture accepts a gain, with its opponent in each Seed Pair drawn from the mixture by its chances. `plays_aggressively` has no step to nudge, so it is tried as a challenger of its own with its other value. A Calibration stops once 10 challengers in a row fail to join, or when the user stops it. A Villain plays one set, not a blend, so a Calibration offers the single member that does best against the Nash Mixture.

Two alternatives were rejected:

- **Champion against challenger**, because it can go in circles (B beats A, C beats B, A beats C) without showing it.
- **One weight at a time**, because a single change moves too few encounters to be seen (A199).

The cost is that SPSA gives each accepted challenger a verdict but gives no single weight a verdict of its own, only how far it moved.

**The final checks.** On seeds the search never used, the offered set plays the defaults the Calibration began with, twice:

- **At Easy, on cross-deck pairings**, where each contender plays both decks from both seats, it must show a gain.
- **At Normal**, it must show no loss.

If either check fails, the Calibration offers nothing. The checks use fresh seeds because the challengers were picked for doing well on the search's seeds. The cross-deck check exists because a Villain never plays a mirror, and weights fitted to mirrors alone could fit mirror dynamics such as symmetric races.

**Adoption.** Nothing in the repo changes until the user accepts a Calibration's report. The report gives the pool, the Nash Mixture, each challenger's verdict and how far each weight moved. Once accepted, its values become the AI Profile's defaults and a dated entry below. A Calibration runs as one command under `tools/guarded.sh`, with five worker processes inside the guard's caps. That plays about 400 Seed Pairs an hour at Easy, so a sequential test of 150 to 800 Seed Pairs takes between 20 minutes and two hours. Its progress, report and candidate profile are kept in `.godot/calibrations/<name>/`, which git ignores. Progress is saved after every Seed Pair, so a Calibration can be stopped and resumed. A Tournament (`tools/ai/tournament.sh`) keeps its files in `.godot/tournaments/<name>/`. Each worker plays every fifth seed and writes a line of JSON for each to its own file, and the seeds are counted in seed order however they arrive, so a Tournament gives the same result with one worker or with five, and one stopped part way is taken up again from its files. The cost is that a slow seed holds the count back while the workers play on past it. `tools/guarded.sh` refuses to start a test run beside a Tournament, and a Tournament beside a test run. In the first Tournament, two identical Easy contenders split every Seed Pair exactly, and the test rejected a gain at the 60th seed (ratio -3.02), as worked out by hand, in 12 minutes with five workers. Played again with one worker and then two, stopped and taken up in between, each of the 27 seeds both runs played came out the same.

**Fixes are measured too.** A change to how the AI plays, such as the fixes in ADR 0020's addendum of 2026-12-06, plays a Mirror Tournament on fresh seeds against the AI without it. It must show no loss. Its point is play that looks sensible, so a gain is welcome but not required. Fixes come before a Calibration, because a Calibration fits the weights to the AI's logic as it stands.

## Calibrations

None yet.
