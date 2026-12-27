# Test triage, 2026-12-02

**Status:** the clear cuts (every REMOVE and REDUNDANT row) were removed on 2026-12-02. That deleted 58 whole files and cut 1,476 tests from 224 others, along with the private helpers and one support file only they used. Four on-request checks from CLAUDE.md were made to skip unless their variable is set, rather than deleted: `test_benchmark.gd`, the tournament's two harness tests, the plain soak and `test_stage_map_soak.gd`. The suite went from 6,100 tests and 1,814 s of test time to 4,188 tests and 1,215 s, all passing. The BORDERLINE and SLOW rows below are untouched, but the Fear of Exposure stall has been fixed (the addenda of engine ADRs 0020 and 0093).

This lists what could go, held to one bar: **a test stays only if its failure could break play** (wrong rules, an AI that stalls or plays illegally, a decision the player can't answer, lost progress, a crash). The BORDERLINE and SLOW tests still open are listed in [test_triage.tsv](test_triage.tsv), one row each: area, file, test, verdict, category, seconds, `covered_by`, reason. The removed rows are in the commit that removed them.

Times are each test's own time in the last full run (2026-12-02 10:47): 6,100 tests, 1,814 s of process time, about 6 minutes of wall time at 6 jobs. Each review read the test bodies but ran nothing; only the Fear of Exposure stall below was confirmed by running it.

## Summary

| Verdict | Tests | Seconds | What it means |
|---|---|---|---|
| REMOVE | 1,589 | 466 | Guards nothing that affects play |
| REDUNDANT | 337 | 133 | Another kept test already checks it (`covered_by`) |
| BORDERLINE | 645 | 258 | Your call; the groups are below |
| SLOW | 40 | 275 | Keep what it checks, but make the test cheaper |
| Not flagged | 3,489 | 682 | Keep |

**Clear cuts** (REMOVE and REDUNDANT): 1,926 tests (32%) and about 600 s (33%). Adding every BORDERLINE group makes it 2,571 tests and about 858 s.

REMOVE by category: visual 503 tests / 168 s, motion 320 / 63 s, layout 262 / 67 s, polish 182 / 64 s, tooling 181 / 81 s, wording 137 / 25 s.

By area, flagged tests / seconds:

| Area | REMOVE | REDUNDANT | BORDERLINE | SLOW |
|---|---|---|---|---|
| Encounter GUI, a–h | 309 / 41 | 18 / 19 | 11 / 6 | 5 / 41 |
| Encounter GUI i–r, card faces | 421 / 25 | 121 / 1 | 153 / 3 | – |
| Encounter GUI, s–z | 272 / 106 | 59 / 29 | 13 / 6 | – |
| Other screens, menus | 487 / 239 | 14 / 12 | 59 / 27 | 5 / 41 |
| Run, Content, tools | 81 / 8 | 16 / 14 | 62 / 19 | 8 / 22 |
| Rules engine | 7 / 0 | 95 / 22 | 23 / 2 | 16 / 31 |
| AI | 12 / 48 | 14 / 36 | 324 / 195 | 6 / 141 |

The rules engine is already lean (102 clear cuts of about 1,960). Most of the bloat is in the GUI.

### The biggest clear cuts

- **Stage Map Scenery**: 21 tests, 92 s. Scenery is drawn behind the Nodes, a click finds its Node by position, and Scenery uses its own random generator, so it can't touch play. Only its `validate()` test stays.
- **Deckbuilder looks and order**: 101 tests, 85 s.
- **Glow, breath, blink, flights, easing, dither, Steel Rim, stack colors and arrows, the main menu's soldier, wisp and logo**: 59 whole files go.
- **Tap Preview**: all of `test_screen_tap_preview.gd`, 15 s. It only feeds a glow.
- **`test_encounter_layout.gd`**: 67 of its 75 tests are pure geometry. The 8 kept ones guard that regions don't overlap and that the player can reach the drop zone and click targets.

## Decisions for you (BORDERLINE)

1. **AI play-quality tests: 323 tests, 195 s.** These check that the AI picks a *better* play, not a legal one. Cutting them is the biggest saving. The catch is that for convoke, improvise, adventure, X costs, explore and similar, these are the only checks that the AI answers that decision legally. The soak plays only three authored decks. If they go, keep one legality check per decision type, or widen the soak's decks. The payment-planner tests also guard the Hero's Auto-tap (ADR 0031), so keep those.
2. **Generated rules text: 158 BORDERLINE + 112 REDUNDANT, about 7 s.** Wrong rules text misleads the player, but it costs almost no time. In `test_ability_text.gd`, 112 synthetic tests repeat wording that `test_each_authored_card_prints_its_oracle_wording` already checks on every real card. Keep that one test and the 112 can go. Drop it and the 112 become borderline again.
3. **Developer launch flags, start form and debug run: about 73 tests, 13 s, marked REMOVE.** These cover `--potions=`, `--armor=`, `--store`, `--trove`, `--screenshot=`, the Start Form and the debug run's Playtest Bolt. No player reaches them, but `/add-potion`, `/add-armor` and CLAUDE.md's screenshot commands rely on them. One smoke test per flag might be worth keeping.
4. **Playtest bug reports, Discord post, Run Log sharing: 38 tests, 9 s.** 26 are marked REMOVE as tooling. The 12 consent checks (nothing is sent without the player's yes) are BORDERLINE.
5. **Licensing: Godot license, Fan Content notice, art-attribution completeness.** These are cheap and protect you legally, not gameplay.
6. **Code hygiene: 23 tests, 1 s.** These cover self-naming, the run and GUI boundaries, and static typing. Keep the determinism scan whatever you decide, since replay and saving depend on it.
7. **Rules for mechanics no card uses: 10 tests.** These cover blocking an additional attacker, damage that stays, extra land plays from an Emblem, instant-speed equip from an Emblem, two name changes, and a search that puts the card into the graveyard or exile. ADR 0001 says such rules shouldn't exist. Check that no Boon, Mod or Armor uses them first, since the review only searched `content/`. If none does, the code could go with the tests.

## Make these cheaper, don't delete (SLOW and setup)

**A real bug, not just a slow test.** `test_a_full_agent_with_three_forests_and_nothing_else_does_not_cast_fear_of_exposure` takes 71 s because the AI's cheap rollout policy (`_cheap_priority` in `ai_agent.gd`) always picks the costliest castable spell. Fear of Exposure is offered even though its tap cost can't be paid alongside its mana (`TurnProcedure._may_cast` checks them separately). Its cast gets stuck and rewinds, and the policy picks it again. A probe confirmed it: one rollout from that board used all 1,500 answers (`ROLLOUT_DECISION_CAP`), about 2.1 s, and never left Game Turn 5. Fear of Exposure is in the green Starting Pool, and any cast that rewinds as stuck loops the same way, so the Villain can stall in a real encounter.

Other slow tests:
- **AI whole-phase tests at two levels.** Mirroring (49 s), equipment and reconfigure (about 10 s each), Disciple (20 s), Apprentice (16 s). `AiScenario.ready_with` fills the deck by repeating the test's free cards, so every rollout casts about seven free spells. Use filler cards that cost mana, ask one question instead of playing a whole phase, and test one level.
- **Benchmark and tournament: 47 s in every run.** They print reports and assert almost nothing. Run them only when `MODMOX_FULL_BENCHMARK` or `MODMOX_TOURNAMENT_SEEDS` is set. The plain soak repeats the seed and decks of the soak with Boons and a Potion, so one of them is enough.
- **Deckbuilder.** `DeckbuilderSample.make()` owns three of every Content card, so each test costs about 1 s and the first in a file about 5.5 s, and this grows with every card added. The worst tests are 20 s and 7 s, because they build every face. A small fixed sample would save more than any deletion.
- **Whole-encounter GUI tests.** The presenter's 19.5 s full encounter could use a shorter encounter. Auto-tap's 15.5 s test plays six real-deck encounters only to check the preview.
- **Encounter screen setup.** Every `test_screen_*` test builds a full screen and plays to the first main phase, at least 0.35 s, often after searching up to 400 seeds for an opening hand. The combat tests play turns until the Villain attacks, 1–2.4 s each. Stacked decks, or a setup that starts at the decision, would help.
- **Seed searches in the rules tests.** `Scenario.find_engine` tries up to 300 seeds and `top_ready` up to 3,000. Examples:
  - `_mechanist_ready()` costs 3 s in each of 4 tests in `test_looking_at_the_top_cards.gd`.
  - The five-Elf setups take 1 s each.
  - `test_exiling_from_graveyards` repeats the same 0.28 s search in every test.
  Fixed seeds or one search per file would fix these.
- **A trap in `Scenario.pass_to_blockers()`.** It plays out the whole encounter if no blockers decision comes, so the Cooped Up can't-block test takes 2.95 s instead of 0.1 s.
- **Run tests.** About 200 tests spend about 0.4 s reloading all card Content on their first Run. A static Content cache could save about 60 s. The Store stock tests roll 1,600–3,200 Stores each where a few hundred would do. `test_stage_map_generator` rebuilds the same 40 maps in each of its 11 tests. The Run Log tampering tests could share one played run, saving about 14 s.

## Notes

- Nine REDUNDANT rows point at a test that is itself flagged. All nine are visual or polish (mulligan button text, Emblem window reopening, glow rows), so both sides can go.
- `test_main_menu.gd`'s `_menu()` reads the player's real save path, so it isn't hermetic. That's worth fixing whatever is decided.
- What looks removable but was kept on purpose:
  - Any "takes no clicks" check on a full-screen layer.
  - Card-face state (tapped, sick, damage, counters, stun) and the Villain's hand count.
  - Each mechanic's copy-and-replay test, since no generic test covers every field.
  - The `*_saved_with_its_card` Content tests.
  - Scene Fade's guards against staying black or blocking input.
  - Satchel paint caching, which guards against a multi-second stall.
