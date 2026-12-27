# A machine-learning Magic opponent for one set: prior work, data, and first steps

Date: 2026-12-16

## Summary

- **TRK is real**: *Magic: The Gathering | Star Trek*, a 316-card main set, released on MTG Arena on November 10 and in tabletop on November 13, 2026, and draftable on Arena until February 2, 2027. It is the latest released expansion.
- **17Lands publishes TRK draft and game data, but no TRK replay data.** Its public data never records decisions: game data is one row per game, and replay data (for the sets that have it) is per-turn aggregates with no order, targets or priority passes. It can teach a value function and supply real decks; it cannot supply (state, action) pairs.
- **No published project has shown a Magic agent near strong-human level.** The two closest (a Rust-engine self-play stack and an AlphaZero-style agent on XMage) both say plainly that they are below strong humans, and both needed 10⁴ to 10⁵+ self-play games per result.
- **Neighboring games reached expert level** with very large compute (Stratego, StarCraft II), millions of human decisions plus self-play (Mahjong), or a small fixed game with a fast simulator (DouDizhu). Hearthstone is the nearest precedent; the same agent was later shown to be highly exploitable in a simpler card game.
- **"Nash" here can only mean a population equilibrium**: a pool of agents and the mixture of them nothing in the pool beats. The project's Calibration already computes exactly that. CFR-family equilibrium methods are out of reach for full Magic.
- **Simulation throughput is the binding constraint**: about 800 Easy encounters an hour today, against the ~500,000 games the cheapest comparable result used.
- **TRK costs about 300 new Card Specs and roughly eight new mechanics** before any training on it can begin.
- **Recommended first experiment**: a headroom check, then a learned value function in place of the Board Evaluator, on the decks already in Content, judged by the existing Tournament. No new infrastructure, about two weeks.

## 1. What TRK is

| Fact | Value | Source |
| --- | --- | --- |
| Full name | *Magic: The Gathering \| Star Trek* (Scryfall: "Star Trek"), a Universes Beyond set | [Wizards, "Collecting Star Trek"](https://magic.wizards.com/en/news/feature/collecting-star-trek), [Scryfall](https://scryfall.com/sets/trk) |
| Codes | TRK main set; TRC Commander; SDS "Stardates" cards | [Wizards](https://magic.wizards.com/en/news/feature/collecting-star-trek) |
| Release | MTG Arena November 10, 2026; prerelease November 6–12; tabletop November 13 | [Wizards](https://magic.wizards.com/en/news/feature/collecting-star-trek); Scryfall's `released_at` is 2026-11-13 ([API](https://api.scryfall.com/sets/trk)) |
| Size | 81 commons, 110 uncommons, 80 rares, 25 mythics, plus 10 common dual lands and 10 basic lands: 316 | [Wizards](https://magic.wizards.com/en/news/feature/collecting-star-trek) |
| Legality | "legal in all formats"; Standard-legal | [Wizards](https://magic.wizards.com/en/news/feature/collecting-star-trek), [release notes](https://magic.wizards.com/en/news/feature/star-trek-release-notes) |
| Draftable on Arena | Yes: Premier Draft, Pick-Two Draft and Traditional Draft November 10 – February 2; Quick Draft November 19–28 and December 8–21; Sealed to December 8 | [Wizards, Arena event schedule](https://magic.wizards.com/en/news/mtg-arena/star-trek-event-schedule) |
| Is it the latest? | Yes. Scryfall's next expansion is "Nauctis: The Sunken Realm" (NAU), dated 2027-02-05 | [Scryfall sets API](https://api.scryfall.com/sets) |

Scryfall's search for TRK cards numbered 316 or lower returns 311 distinct cards (basics count once): 96 common, 110 uncommon, 80 rare, 25 mythic; 166 creatures, 104 legendary cards, 17 Spacecraft, 10 Sagas, 10 Planet lands, no planeswalkers (my tally of [Scryfall search results](https://scryfall.com/sets/trk), 2026-12-16).

**Mechanics**, from Wizards' [mechanics article](https://magic.wizards.com/en/news/feature/star-trek-mechanics) and [release notes](https://magic.wizards.com/en/news/feature/star-trek-release-notes); card counts are my tally of Scryfall's `keywords` field:

| Mechanic | Kind | What it does | Cards |
| --- | --- | --- | --- |
| Beam me up | new keyword ability | Cast an instant or sorcery from your graveyard, returning a creature you control to its owner's hand as part of the cost; the spell is exiled afterward | 10 |
| Face a dilemma | new rules term | You face a dilemma whenever you choose one or more modes; other abilities trigger on it | 9 |
| Strange New Worlds | new ability word | Counts differently named lands you control | 13 |
| Federation | new ability word | Counts creature types among non-Borg creatures you control | 6 |
| Assimilate | new keyword action | Take control of a creature (or return one from a graveyard); it gets a +1/+1 counter and becomes a Borg artifact creature | 2 |
| Station / Spacecraft | returning | Tap another creature, sorcery speed, to put charge counters equal to its power on the Spacecraft; at thresholds it gains abilities and may become an artifact creature | 17 |
| Landfall, Planet lands | returning | Triggers on a land entering; Planet is a land type with no rules of its own | 9; 10 |
| Sagas | returning | Present per Scryfall's `layout: saga`; not discussed in the mechanics article | 10 |
| Battlefront, Seek out | new, Commander only | Not in the draft set | — |

Evergreen and deciduous keywords also appear: surveil (22 cards), investigate (6), basic landcycling (5), ward (5), Treasure (5), equip (4), kicker (3), and about 48 modal cards.

## 2. 17Lands data and Arena logs

**What 17Lands publishes.** The [public datasets page](https://www.17lands.com/public_datasets) offers three kinds of file per set and format, as gzipped CSV, "licensed under a Creative Commons Attribution 4.0 International License" unless otherwise noted:

- **Game data**: "one row per game. It lists cards that were in the deck, in the opening hand (i.e. the one that was kept), or drawn later in the game."
- **Draft data**: "one row per pick, with information about what they had picked previously, how the matches went, and the user's overall win rate."
- **Replay data**: "one row per turn. It includes cards drawn, cards cast, creatures attacked with, damage dealt, etc."

**Schema.** 17Lands' own [column-type helper](https://data.17landscapes.com/analysis_data/helper_files/replay_dtypes.py) lists the columns:

- Per game: `rank`, `opp_rank`, `main_colors`, `opp_colors`, `on_play`, `num_mulligans`, `num_turns`, `won`, the buckets `user_n_games_bucket` and `user_game_win_rate_bucket`, and one count column per card for `deck_*`, `sideboard_*`, `opening_hand_*`, `drawn_*` and `tutored_*`.
- Replay, for each turn `N` and each of `user`/`oppo`: `cards_drawn`, `lands_played`, `creatures_cast`, `non_creatures_cast`, `instants_sorceries_cast`, `abilities`, `creatures_attacked`, `creatures_blocked`, `creatures_unblocked`, `creatures_blocking`, `combat_damage_taken`, `creatures_killed_combat`, `mana_spent`, and end-of-turn (`eot_`) lands, creatures and noncreatures in play, life and poison; plus `candidate_hand_N` (mulligan candidates) and `opening_hand`.

**What is hidden or missing.** The opponent's hand is a count (`eot_oppo_cards_in_hand` is a float; the user's is a list), as are the opponent's draws. Nothing in the schema records the order of plays within a turn, targets, which blocker blocked which attacker, priority passes, or the stack. Replay data is a per-turn summary, not a decision log.

**TRK availability.** As of the page's 2026-12-08 update, TRK has draft data and game data for `PremierDraftCombined`, `PickTwoDraft`, `TradDraft`, and game data for `SealedCombined` and `TradSealed`. **The replay column is empty for every TRK row**, as it is for FRA and ECL; HOB, MSH, SOS and TMT have it ([same page](https://www.17lands.com/public_datasets)). The TRK replay URLs return 404. Card and ability ID lists were updated for TRK on 2026-11-25.

**How much.** A secondary source reading 17Lands on November 15 reports "more than 170,000 games" of TRK Premier Draft five days after release, averaging 8.648 turns, with 54.3% wins on the play ([MTG Arena Zone](https://mtgazone.com/limited-weekend-update-star-trek-red-alert-the-red-shirts-are-winning/)). The TRK Premier Draft game file is 17.3 MB compressed; HOB's is 22.1 MB and its replay file 179 MB (HTTP `Content-Length`, 2026-12-16). I did not download them, so row counts are not verified; expect hundreds of thousands of games per set against the owner's hundreds to thousands.

**The site's terms** forbid obtaining material "through any means not intentionally made available" ([Terms of Service](https://www.17lands.com/terms_of_service)): use the published files, not the site's internal API.

**A player's own log.** Arena writes `Player.log` when "Detailed Logs (Plugin Support)" is on; Wizards provides no API or format documentation (secondary: search results for [Wizards' support article](https://mtgarena-support.wizards.com/hc/en-us/articles/360000726823-Creating-Log-Files) and tracker guides; the format is reverse-engineered). The [17Lands client](https://github.com/rconroy293/mtga-log-client) is open source (GPL-3.0, Python, last pushed 2026-04-14). Its [source](https://github.com/rconroy293/mtga-log-client/blob/master/src/python/seventeenlands/mtga_follower.py) shows what a game upload holds: every `GREMessageType_GameStateMessage` and `GREMessageType_QueuedGameStateMessage` (the server's state updates, with `turnInfo` phase, step and turn), UI messages, and from the client side only `ClientMessageType_SelectNResp`; mulligans are derived from `ClientMessageType_MulliganResp` pending states. An independent parser, [manasight-parser](https://docs.rs/crate/manasight-parser/latest) (Rust, MIT/Apache), [recognizes](https://docs.rs/crate/manasight-parser/latest/source/src/parsers/client_actions.rs) exactly three client decision messages: `MulliganResp`, `SelectNResp` and `SubmitDeckResp`.

What follows: **mulligans are recoverable directly. Casts, attacks, blocks and targets are recoverable only by diffing successive game-state messages**, which is presumably how 17Lands builds its per-turn columns. Priority passes, the most common decision in Magic, leave no message of their own, and a pass with no legal alternative cannot be told from a meaningful one without re-deriving the legal actions. No primary source says which fields a game-state message carries, so treat fine-grained recovery as unproven until tried on one real log.

**Verdict for imitation learning.** Public data: nothing usable for a policy; usable for a value function on sets with replay data (end-of-turn board, life, hand size → `won`); excellent for decks (the `deck_*` columns are real 40-card lists with results, filterable to strong players by `user_game_win_rate_bucket` and `rank`). Own logs: hundreds to thousands of games yield perhaps 10⁴–10⁵ reconstructed decisions (my estimate) after real parsing work. For scale, Suphx trained each of its models on 4 to 15 million human state-action pairs ([Li et al.](https://ar5iv.labs.arxiv.org/html/2003.13590)). The owner's logs are a test set and a rules-conformance check, not a training set.

## 3. Prior Magic gameplay AI

| Project | Engine, card pool | Method | Measured result | Alive? |
| --- | --- | --- | --- | --- |
| [Forge AI](https://github.com/Card-Forge/forge/wiki/ai) | Forge (Java), near-complete card pool | Heuristics per effect API, some per-card logic | Maintainers: "The AI is *not* 'trained'. It uses basic rules and can be easy to overcome knowing its weaknesses"; best with aggro and midrange, "pretty bad for most combo decks." No strength number. They add: "If you want to train a model for the AI, please do." | Yes |
| [XMage AI](https://github.com/magefree/mage) | XMage (Java), "over 32 000 unique cards" | README claims "smart and fast AI opponents"; a minimax "mad" player and an MCTS player exist ([testing tools page](https://github.com/magefree/mage/wiki/Development-Testing-Tools)) | None published. The [AI Players wiki page](https://github.com/magefree/mage/wiki/AI-Players) is a placeholder | Yes |
| [Ward & Cowling 2009](https://doi.org/10.1109/CIG.2009.5286501) | Custom, simplified | Monte Carlo search for card selection, with and without rule-based rollouts | Abstract only reached (via [dblp](https://dblp.org/rec/conf/cig/WardC09.html)): Monte Carlo search "promising" | Paper |
| [Cowling, Ward & Powley 2012](https://eprints.whiterose.ac.uk/75050/) | Custom: decks of only lands and creatures, in one color, fixed | Ensemble-determinized MCTS with move pruning and binary decision trees | The hand-built expert-rules player won 48 of 114 games (42.1%) against 7 self-rated strong local players; the best MCTS variants were "slightly better than the expert player" | Paper |
| [manabot / managym](https://github.com/loopflowstudio/manabot) | Own Rust engine; 1,569 playable cards (TLA, FDN, FRA, part of VOW) | Self-play policy/value network on terminal outcome only; graph attention over card "rules program" tokens; determinized PUCT, flat Monte Carlo and belief sampling beside it | ~514,000 games (95.5M decisions) for "$7.76 on a Colab L4" over 7,859 17Lands trophy decks: 65.6% against its own fast heuristic. "That is proof of life — not yet a strong human drafter." Search adds 12.5–17.4 points, 22.7 with oracle hands, at 0.9–3.5 s a decision. Zero-shot to another set: 65.6% → 45.5%. No human results | Yes (v0.4.0, MIT) |
| [jace](https://github.com/ryansaxe/jace) | managym | Self-play actor-critic, belief model, local search | None reported | Yes, early |
| [MageZero](https://github.com/WillWroble/MageZero) | Fork of XMage; one deck at a time | AlphaZero-style MCTS with a graph network; PyTorch trainer | Against five minimax bots: 47.9% average, where the author estimates a human at ~61%; one deck went from 16% (minimax pilot) to 66%. ~800 games/hour on 16 threads at 300 simulations; "about 20K MCTS games is enough for most decks" ([FAQ](https://github.com/WillWroble/MageZero/blob/main/faq_goals.md)). The search sees hidden information: "Training games are deterministic," with leakage about draws and hands | Yes (pushed 2026-12-16, MIT) |
| [Argentum Engine](https://github.com/rwaldron/argentum-engine) (fork of wingedsheep's) | Kotlin; Portal, Onslaught block, Khans, Dominaria | Ships a gym API, HTTP server for Python trainers, JVM PUCT self-play loop | No trained agents or numbers on the page | Yes |
| [MTG-Causal-RL](https://arxiv.org/abs/2605.06066) (May 2026) | Gymnasium environment, five Standard archetypes, 478 masked actions; engine not named in the abstract | Masked PPO and a causal-critic variant | Beats random; no human or strong-bot comparison in the abstract | Paper |
| [mage-bench](https://mage-bench.pages.dev/docs/about) | Fork of XMage | LLMs choose among legal actions through tools; Elo among models | The project's own words: "frontier models play pretty bad Magic." No human or bot baseline | Yes |
| Arena's Sparky | Arena | Not documented | No developer account of its design found; not verified | — |

Also relevant: optimal play in unrestricted Magic "is at least as hard as the Halting Problem" ([Churchill, Biderman & Herrick](https://arxiv.org/abs/1904.09828)), which bounds theory, not Limited practice.

**Reading the table.** Every measured result is against a bot. The only human comparisons are a 2012 creatures-only variant and one author's estimate that his agent is below human level. The two live self-play projects both report the same unsolved problems: long-horizon value under hidden information, and search that is too slow to feed back into training.

## 4. Draft and deckbuilding ML

- [Ward et al., "AI solutions for drafting in Magic: the Gathering"](https://arxiv.org/abs/2009.00655): "over 100,000 simulated, anonymized human drafts" from Draftsim; of four bots a deep network best emulated human picks.
- [Bertram, Fürnkranz & Müller 2021](https://arxiv.org/abs/2105.11864) (IEEE CoG): a contextual preference network that "learns to compare two possible extensions of a given deck." The 17Lands data source is per a search snippet, not the abstract.
- [The same authors, 2024](https://arxiv.org/abs/2407.05879) (IEEE CoG): card representations from numerical, nominal and text features "predict 55% of human choices on completely unseen cards," motivated by new sets shifting the pool.

**What transfers**: representing a card by its features instead of an ID (manabot's "rules program tokens" are the gameplay version; reading them lifted a zero-shot probe "from 0% to 91.7%", [README](https://github.com/loopflowstudio/manabot)). **What does not**: drafting is supervised learning on complete (state, action) records, which gameplay data lacks (section 2), with no opponent model, hidden hand or long horizon. For a single-set pilot, the draft data matters mainly as a source of realistic decks.

## 5. Neighboring games with real results

**Hearthstone and Legends of Code and Magic (ByteRL).** An end-to-end policy trained with "optimistic smooth fictitious play" to "find a Nash Equilibrium" won both tracks of the COG 2022 LOCM competition ([Xi et al.](https://arxiv.org/abs/2303.04096)). Applied to Hearthstone, it won every best-of-five against a streamer whose "best rank was top 10 of the official league in China region," deckbuilding included ([Xiao et al.](https://arxiv.org/abs/2303.05197)). This is the nearest precedent to the owner's goal. Two cautions: neither abstract states compute, and [Haluska & Schmid](https://arxiv.org/abs/2404.16689) later showed "its play in Legends of Code and Magic is highly exploitable." Beating a strong human and being near equilibrium are different things.

**Yu-Gi-Oh ([ygo-agent](https://github.com/sbl1996/ygo-agent)).** RL in JAX on the ygopro-core C++ engine through envpool, with LLM embeddings of card text. Its strong model trained on "over 100M games (equivalent to training on 32 4090 GPUs for 5 days)"; a laptop run reached ~1,000 steps a second. No measured human results in the README; league and MCTS are roadmap items. Lesson: a C++ engine with vectorized stepping is what makes 10⁸ games possible.

**Pokémon.** For the trading card game I found only small PPO self-play projects that beat random play ([pkm-cabt-ppo](https://huggingface.co/TomatoCream/pkm-cabt-ppo), search snippet only). For the video game's battles, [Metamon](https://arxiv.org/abs/2504.04395) reconstructed first-person views from a decade of spectator logs, trained transformers by imitation, offline RL and self-play fine-tuning, with no search, and reached "inside the top 10% of active players." It shows humans-first-then-self-play working in a hidden-information game, on decision-level human data of a kind Magic does not publish.

**Stratego (DeepNash, R-NaD).** Model-free self-play "without search" that converges to an approximate Nash equilibrium; 84% (42 of 50) against human experts on Gravon and a top-3 rank ([Perolat et al.](https://arxiv.org/abs/2206.15378)). Compute: "768 TPU nodes used for Learners and 256 TPU nodes for Actors" ([full text](https://ar5iv.labs.arxiv.org/html/2206.15378)). Proof that equilibrium-seeking RL scales to a huge hidden-information game, at a cost no individual can pay.

**Poker (Libratus, Pluribus, ReBeL) and Student of Games.** Pluribus's blueprint took "eight days on a 64-core server," under 512 GB of RAM, "less than $150" ([Meta AI](https://ai.meta.com/blog/pluribus-first-ai-to-beat-pros-in-6-player-poker/)): cheap, but only because poker's state abstracts to cards and bets. [ReBeL](https://arxiv.org/abs/2007.13544) combines RL and search over public belief states and "provably converges to a Nash equilibrium in any two-player zero-sum game"; [Student of Games](https://arxiv.org/abs/2112.03178) unifies this with AlphaZero-style search across chess, Go, poker and Scotland Yard. Both reason over a public belief state: the distribution over what each player might hold. In heads-up hold'em that is 1,326 two-card hands; in Limited Magic it is every hand drawable from an unknown 40-card deck. I found no demonstration at that scale. Libratus was not re-read here.

**NFSP and PSRO.** [NFSP](https://arxiv.org/abs/1603.01121) was "the first scalable end-to-end approach to learning approximate Nash equilibria without prior domain knowledge" and showed that "common reinforcement learning methods diverged" in Leduc poker. [PSRO](https://arxiv.org/abs/1711.00832) trains "approximate best responses to mixtures of policies" and picks the mixture by empirical game-theoretic analysis. PSRO is the template that fits a slow simulator: few, expensive policies and a small matrix game solved exactly.

**StarCraft II (AlphaStar).** A league of main agents and exploiters, ranked "above 99.8% of active players." It started from imitation: the supervised policy alone "played the game better than 84% of active players," and learning from human games was key ([DeepMind](https://deepmind.google/discover/blog/alphastar-grandmaster-level-in-starcraft-ii-using-multi-agent-reinforcement-learning/)). Compute figures are in the Nature paper, not re-verified here.

**DouDizhu (DouZero).** Deep Monte Carlo value learning with action encoding and parallel actors, "from scratch in a single server with four GPUs," in "days of training," first of 344 agents on Botzone ([Zha et al.](https://arxiv.org/abs/2106.06135)). The encouraging case: a hidden-information card game with a large combinatorial action space, learned with plain Monte Carlo returns and no search. But the game is one fixed 54-card deck with a trivial simulator.

**Mahjong (Suphx).** Supervised learning on 4–15 million human state-action pairs per model, then self-play RL: "each RL agent was trained using 1.5 million games" on "44 GPUs" for two days; 10 dan on Tenhou, "above 99.99% of all the officially ranked human players" ([Li et al.](https://arxiv.org/abs/2003.13590), [full text](https://ar5iv.labs.arxiv.org/html/2003.13590)).

**What this implies for a solo developer.** Expert-level results needed 10⁶ to 10⁹ games, or millions of human decisions, or both. The cheap successes had simulators that play thousands of games a second. The lever that matters is games per hour, then sample efficiency: card features instead of IDs, search at decision time, and a narrow target (one set, a fixed population of decks).

## 6. What "Nash" can realistically mean

Limited Magic between two fixed decks is a two-player zero-sum game of imperfect information, so a Nash equilibrium exists and is unexploitable. Three routes claim to approach one.

**(a) Equilibrium-finding algorithms** (CFR and its deep variants, ReBeL, R-NaD). Shown at poker scale on one server, at Stratego scale on about a thousand TPU nodes (section 5). CFR needs to traverse or abstract the information-set tree, and Magic's information sets (a hand from an unknown deck, crossed with a board of arbitrary permanents) have no known abstraction. **Out of reach.** One finding softens this: across more than 7,000 training runs on five games with exact exploitability, "FP-, DO-, and CFR-based approaches fail to outperform generic policy gradient methods" ([Rudolph et al.](https://arxiv.org/abs/2502.08938)). Plain self-play policy gradient, well tuned, is not known to be worse at equilibrium-seeking than the purpose-built methods.

**(b) Self-play with search over sampled hidden states** (determinization, as the project's Flat Monte Carlo already does, or PUCT over sampled worlds as manabot and MageZero do). Determinization has known flaws, strategy fusion and non-locality: it plans as if it could act differently in each sampled world ([Long et al., AAAI 2010](https://ojs.aaai.org/index.php/AAAI/article/view/7562); [Cowling, Powley & Whitehouse, ISMCTS](https://eprints.whiterose.ac.uk/75048/)). It carries no equilibrium guarantee and cannot learn to bluff or to play around a card by design. It still works well in practice where outcomes in sibling worlds are correlated (Long et al.). **This is the only route shown to run at Magic scale**, and what it has shown is "beats heuristic bots" (section 3).

**(c) Behavior cloning, then self-play** (AlphaStar, Suphx, Metamon). The strongest route in neighboring games, and it gives human-like play, which matters for a test opponent. **Blocked for Magic by data**: no public source has decision-level records (section 2).

**The realistic meaning.** Fix the population of decks (real TRK decks from 17Lands game data). Keep a pool of agents. Solve the matrix of their head-to-head scores for the mixture no pool member beats, and train each new agent against that mixture. That is PSRO with a small pool, and it is what ADR 0123's Calibration Pool and Nash Mixture already do for weight sets, with an exact simplex solve and a sequential test for admission. Replacing "a set of 33 weights" with "a network checkpoint" changes nothing in that machinery. It yields an agent unexploitable *by anything in the pool*, not by a human: Haluska & Schmid's result on ByteRL is the warning. Say "population equilibrium," not "Nash equilibrium of Magic."

## 7. Engineering reality for this project

**Where the engine and AI stand** (from ADR 0020, ADR 0123, the roadmap and the code):

- Every Agent answers through one synchronous call, `MmAgent.answer(decision, view, source)`, over about thirty decision kinds, and reads only its Player View and Simulation Copies whose hidden cards are re-dealt. A learned agent is one more `MmAgent`; the fairness boundary is already what an ML observation needs.
- The AI already scores an option by playing it out on a copy and calling the Board Evaluator, a linear sum of 31 tuned worths. A learned value function drops into that seam.
- Tournaments, seat-swapped Seed Pairs, mirror and cross pairings, the SPRT with a 0.06 margin, and the Nash Mixture exist and resume from files. ADR 0123 lists no Calibration run yet.
- Hidden cards are re-dealt from the opponent's real deck (ADR 0020, A157): the AI knows the decklist. A Limited opponent does not. ADR 0020 anticipates replacing this with a generic pool.

**Throughput, from the ADRs' own measurements.** A Simulation Copy costs about 0.5 ms; a two-turn rollout about 40 ms; an Easy encounter about 23 s of one core on the 12 Content decks; a Normal encounter about 90 s (on three decks). Five workers play about 400 Seed Pairs an hour at Easy: 800 encounters an hour, 19,000 a day.

| Reference point | Games | At 800 an hour |
| --- | --- | --- |
| MageZero, per deck | ~20,000 | 1 day |
| manabot `tla-v1` | ~514,000 | 27 days |
| Suphx, per RL agent | 1,500,000 | 78 days |
| ygo-agent's strong model | 100,000,000 | 14 years |

So the engine can afford a value function or a deck-local policy, and cannot afford a from-scratch general policy. ADR 0020 says most of an encounter's time is the Combat Oracle's duels. **What needs measuring before any plan is fixed**: encounters an hour with all 16 cores under the guard; the share of time in the Combat Oracle, in `simulation_copy()`, and in rollouts; the cost of extracting one feature vector from a Player View; and the cost of one network forward pass in GDScript at the width chosen.

**Feeding a Python trainer.** [Godot RL Agents](https://github.com/edbeeching/godot_rl_agents) (MIT) links Godot to Stable-Baselines3, Sample Factory, RLlib and CleanRL. Its plugin's [sync node](https://github.com/edbeeching/godot_rl_agents_plugin/blob/main/addons/godot_rl_agents/sync.gd) is a `StreamPeerTCP` client (default port 11008) with `action_repeat` and `speed_up` settings, and training supports `--n_parallel` environment processes ([docs](https://github.com/edbeeching/godot_rl_agents/blob/main/docs/ADV_STABLE_BASELINES_3.md)). It is built for real-time game loops (my reading of those settings); this engine is turn-based, deterministic and headless with a variable list of legal answers per decision, so the fit is poor. A simpler path already exists: tournament workers write one JSON line per seed. Have them write (features, outcome) lines and train offline from files. No socket is needed until training must steer play online, and then a line protocol over `StreamPeerTCP` or stdin is enough ([`OS.read_string_from_stdin`](https://docs.godotengine.org/en/stable/classes/class_os.html) blocks on a pipe until data arrives).

**Running a network inside Godot.** Three options:

1. **Hand-rolled inference in GDScript**: weights in a resource, a forward pass over `PackedFloat32Array`. Right for a small MLP; keeps the project free of native dependencies and keeps answers reproducible on one machine. Speed must be measured. Cross-platform float reproducibility matters because saves replay the decision log.
2. **ONNX Runtime through C#**: what Godot RL Agents does ([`ONNXInference.cs`](https://github.com/edbeeching/godot_rl_agents_plugin/blob/main/addons/godot_rl_agents/onnx/csharp/ONNXInference.cs) uses `Microsoft.ML.OnnxRuntime`, in "the mono version of the Godot Editor"). The project is GDScript-only, so this means moving to the .NET build.
3. **A GDExtension**: [Godot Native RL](https://www.godotengine.org/asset-library/asset/5358) (MIT, v0.4.0, July 2026, Godot 4.5+) runs policies through ncnn, "statically linked C++, no C#/.NET, no external runtime." Pre-1.0; not evaluated here.

**How much of TRK the engine lacks.** Of TRK's 311 distinct cards, 7 names are already in `content/cards/oracle.json` (five basic lands, Temple Garden, Reckless Impulse). Content holds 783 Card Specs, so TRK is about 300 more, a 40% increase, at the card track's 20 a session. By mechanic, judged by which primitives exist in `addons/modmox_rules/src/` and the roadmap's card track:

| Status | Mechanics |
| --- | --- |
| Present | Surveil, cycling and basic landcycling, kicker, ward, equip, Auras, flashback and escape, modal spells, tokens and Treasure, +1/+1 counters, fight, explore, affinity, mill, counterspells, control changes (ADR 0109), the legend rule |
| Probably composable, not verified | Landfall (`ZoneChangeTrigger` with a land Filter); beam me up (a flashback-like cast with a returned creature as cost); threshold (a count of cards in a zone); Clue and Food tokens with investigate (no "investigate" or "clue" in engine source) |
| Missing | **Station and Spacecraft** (17 cards: charge counters, thresholds, becoming a creature); **Sagas** (10 cards; no lore-counter or chapter support found); **face a dilemma** (a trigger on choosing modes); **Strange New Worlds** and **Federation** (two new counting Values); **assimilate** (control change plus a type-changing effect); singletons discover and sunburst |

Eight or so new primitives, each needing the owner's agreement under the project's rules, plus the long tail of 105 rares and mythics with one-off text. This is the largest single cost in the plan, and it is not ML work.

**Design decisions an ML agent touches.** ADR 0020 says the AI "holds no card-named logic." A network with per-card embeddings is card-named knowledge and would go stale when a Modification rewrites a card. Feature-based card encoding (cost, types, power, toughness, keyword flags, the Timing Tag) keeps the ADR's spirit; either way this needs the owner's agreement and an ADR. Forge is GPL and the 17Lands client is GPL-3.0: read, do not copy.

## 8. First steps

**How far the goal is.** The evidence says near-crusher play is beyond anything published for Magic. The best-resourced open project calls its agent "not yet a strong human drafter"; the best deck-local agent sits below its author's estimate of a human against bots; the only measured human matches are a 2012 creatures-only variant where the bot won 42%. Hearthstone shows the goal is not absurd, with compute its authors did not disclose. Plan for "clearly stronger than Normal, with measured evidence," and treat anything past that as research.

**Stage 0: measure headroom (days, no ML).**

1. Run the first Calibration. It is built and unrun, and it is the baseline any learned evaluator must beat.
2. Run two cross-paired Tournaments against Normal: Hard, and an agent that sees hidden cards (`simulation_copy()` has a `keeps_hidden_cards` switch; the Agent needs a setting to use it). ADR 0020 found Normal beat Easy 52.5%, with 85 of 100 Seed Pairs split by seat and matchup. **If even a cheating or triple-budget agent cannot show a clear gain on these decks, no learned agent will be measurable on them**, and the test bed must change first. manabot's oracle-hands result (+22.7 points) suggests headroom exists in Limited.
3. Take the measurements listed in section 7.

**Stage 1: a learned value function (one to two weeks).** Have Easy self-play workers write, at each end of turn, a feature vector built from the Player View only, with the encounter's result. A day of five workers gives roughly 19,000 games and a few hundred thousand labeled positions. Train a small MLP offline in Python to predict the win. Run it in GDScript as an alternative Board Evaluator behind an AI Profile setting. Judge it by Mirror and cross Tournaments against the Calibrated defaults, claiming a gain at the existing 0.06 margin. It needs no new infrastructure, changes no default, and answers the main question: is leaf evaluation where strength is lost? ADR 0020's tuning pass suggests it may not be (four weight changes each moved at most 6 of 100 Seed Pairs). A null result is cheap and points effort at Stage 3's policy before any is spent on scale.

**Stage 2: make the test bed Limited (in parallel; mostly card work).** Build the deck population from 17Lands game data: real 40-card lists, filtered to a high `user_game_win_rate_bucket`. Re-deal hidden cards from a prior over the set given the opponent's visible colors (17Lands deck frequencies supply it) instead of from the true decklist. Where replay data exists, check the value function's calibration against human end-of-turn positions and outcomes. Replay the owner's own logs through the engine as a rules-conformance test: an agent trained on an engine with a rules bug learns the bug.

**Stage 3: one-step self-play (a month or more, only if Stage 0 shows headroom).** The Agent already picks by scoring each option's after-state on re-dealt copies. Replace the scorer with the value network, drop rollouts, self-play at close to Easy speed, retrain on outcomes, repeat: the loop DouZero ran with Monte Carlo targets. Then let the network replace the CHEAP Agent in rollouts and propose attacks and blocks beside the planners, since ADR 0020 names combat as where most games are decided and where Normal and Easy play alike.

**Stage 4: the population.** Keep checkpoints in the Calibration Pool, train against the Nash Mixture, admit by sequential test. Already built.

**What I would not do.**

- **CFR, ReBeL or R-NaD on the full game**: no belief abstraction exists for Magic and the compute is two to four orders of magnitude out of reach (section 6).
- **Behavior cloning as the foundation**: public data has no decisions, and the owner's logs are 100 times too few (section 2).
- **Godot RL Agents or a gym wrapper first**: a real-time, fixed-action-space bridge for a problem that files solve (section 7).
- **Train on TRK before the engine plays TRK**: three hundred cards and eight mechanics come first, and the pipeline can be proven on today's decks.
- **A per-card-ID network**: it cannot move to the next set and conflicts with ADR 0020; manabot measured the cost of set transfer even with feature inputs.
- **An LLM player**: slow, costly, and by its own benchmark's account "pretty bad."
- **A native engine rewrite up front**: a Rust engine is what bought manabot 514,000 games for $7.76, and something like it is the only path to 10⁶+ games, but it forks the rules authority. Decide after Stage 0's profile says whether the time goes to the engine or to the Combat Oracle's search.

## 9. Addendum, 2026-12-16: the imitation-only route

After reading the above, the owner dropped self-play and the population equilibrium (too much time and compute) in favor of training on human games alone, the humans' lines taken as ground truth. Sections 6 and 8's Stages 3 and 4 no longer apply. What the data allows:

**The public replay data is a turn-level record, not a decision-level one.** From 17Lands' [column-type helper](https://data.17landscapes.com/analysis_data/helper_files/replay_dtypes.py):

| Columns | Type | Meaning |
| --- | --- | --- |
| `user_turn_N_cards_drawn`, `..._eot_user_cards_in_hand` | `str` | Which cards (inferred: a delimited list of Arena card ids) |
| `oppo_turn_N_cards_drawn`, `..._eot_oppo_cards_in_hand` | `int8`, `float16` | Counts only |
| `(user\|oppo)_turn_N_lands_played`, `_creatures_cast`, `_non_creatures_cast`, `_creatures_attacked`, `_creatures_blocked`, `_creatures_unblocked`, `_creatures_blocking` | `str` | Which cards, for that turn |
| `(user\|oppo)_turn_N_(user\|oppo)_instants_sorceries_cast`, `_abilities`, `_eot_..._creatures_in_play` | `str` | Which cards, by whose turn and (inferred) who acted |

Nothing links a blocker to its attacker or a spell to its target, and nothing gives order within a turn, priority or the stack. So the recoverable example is: the user's hand and both boards at the end of the turn before, plus the cards drawn, mapped to *the set of cards cast and the set of creatures that attacked or blocked this turn*. That can teach a turn plan. It cannot teach targets, block assignments, sequencing or when to hold priority.

**Which sets have it** (datasets page, updated 2026-12-08): HOB, MSH, SOS, TMT, TLA, EOE, FIN, TDM, DFT, PIO, FDN, DSK, BLB, MH3, OTJ, MKM, KTK, LCI, WOE, LTR, MOM, SIR, DMU, and partly OM1, AFR, STX, SNC and Powered Cube. **None for TRK, FRA or ECL**, the three newest.

**17Lands' site is off limits.** Its per-game replay pages hold more than the public files, but 17Lands told the owner in writing on 2026-10-21 that "any automated scraping of the site is forbidden", replays and deck lists named (recorded in the owner's other project). Only the public files may be used.

**Decision-level play exists only in raw Arena `Player.log` files** (section 2), and only in logs players hand over. The log fixtures on this machine hold no game messages, so what a real game log yields per decision is still unproven here.

**Two workable shapes.**

- **A turn planner from public replay data.** Hundreds of thousands of games a set, filterable to the top `user_game_win_rate_bucket`. The network proposes the turn's casts, attackers and blockers; the existing planners and search fill in order, targets and block assignments. Not possible for TRK until 17Lands publishes its replay file; provable today on a set that has one.
- **A move policy from the crushers' own `Player.log` files.** Every decision the log records, but hundreds to thousands of games is 10⁴–10⁵ decisions (estimate). At that size the policy is a prior that orders options for the existing search, not a player on its own.

**Limits of "ground truth".** A cloned policy drifts into positions its teachers never reached and has no examples there; errors compound over a game ([Ross, Gordon & Bagnell, DAgger](https://arxiv.org/abs/1011.0686), not re-read here). Even strong players' choices are noisy, and a turn-level label cannot tell a deliberate hold from having nothing to cast. Both argue for keeping search around the learned policy.

**First steps on this route.**

1. Settle what the owner's logs are: raw `Player.log` files, or the public files.
2. If raw logs: list the message types in one game and confirm that casts, targets, attacks, blocks and passes can each be recovered.
3. If public files only: take one replay file for a set whose cards are closest to Content, and measure how well a small model predicts the turn's casts and attackers on held-out games from the top win-rate bucket. That needs no engine work and says whether the signal is learnable.
4. Either way the engine must play the set before the model can be seated as an Agent, and the features must be computable both from the data and from a Player View.

## Not verified / open questions

- **Row counts** of TRK game and draft files: not downloaded. "170,000 games in five days" is a secondary source.
- **`PremierDraftCombined` and `SealedCombined`**: new format labels on the TRK rows; 17Lands does not explain them on the page.
- **Whether TRK replay data will be published.** FRA and ECL never got it; several older sets did.
- **What a `GameStateMessage` contains** (annotations, attack and block state, legal-action lists): no primary documentation exists; inferred from two parsers' source. The manasight article on the log format ([dev.to](https://dev.to/manasightgg/everything-we-know-about-the-mtg-arena-log-file-in-2026-1k7l)) returned 404.
- **Wizards' support article on detailed logs**: seen only through search results.
- **XMage's AI internals and strength**: the official wiki page is a placeholder; a third-party mirror describing `ComputerPlayer6` returned 404.
- **Sparky**: no developer account found.
- **Ward & Cowling 2009** full text (IEEE Xplore) not read; abstract via dblp and search only.
- **ByteRL's compute**, **AlphaStar's compute** (Nature paper), **Libratus's compute**: not found or not re-read.
- **Pokémon TCG** projects: search snippets only.
- **Scryfall's API** refused the fetch tool (HTTP 403) and was read with a plain HTTP client instead; card and keyword tallies are mine from its search results.
- **Engine coverage of TRK** was judged by file names and text search, not by composing cards; `/primitives` on a sample of TRK commons would settle the "probably composable" row.
- **Sagas** are not mentioned in the fetched part of Wizards' mechanics article or release notes (the notes were read only to 100,000 of 249,000 characters); their presence is from Scryfall's layout field.
- No fetched page contained instructions addressed to an automated reader.

## Sources

**1. TRK**
- Wizards of the Coast, "Collecting Star Trek": https://magic.wizards.com/en/news/feature/collecting-star-trek
- Wizards, "Star Trek Mechanics": https://magic.wizards.com/en/news/feature/star-trek-mechanics
- Wizards, Star Trek release notes: https://magic.wizards.com/en/news/feature/star-trek-release-notes
- Wizards, Star Trek MTG Arena event schedule: https://magic.wizards.com/en/news/mtg-arena/star-trek-event-schedule
- Scryfall, set TRK: https://scryfall.com/sets/trk and https://api.scryfall.com/sets/trk ; all sets: https://api.scryfall.com/sets

**2. 17Lands and logs**
- 17Lands public datasets: https://www.17lands.com/public_datasets
- 17Lands replay column types: https://data.17landscapes.com/analysis_data/helper_files/replay_dtypes.py
- 17Lands Terms of Service: https://www.17lands.com/terms_of_service
- 17Lands client: https://github.com/rconroy293/mtga-log-client
- manasight-parser: https://docs.rs/crate/manasight-parser/latest
- MTG Arena Zone, Limited Weekend Update (secondary): https://mtgazone.com/limited-weekend-update-star-trek-red-alert-the-red-shirts-are-winning/
- Wizards support, "Creating Detailed Logs" (via search): https://mtgarena-support.wizards.com/hc/en-us/articles/360000726823-Creating-Log-Files

**3. Magic gameplay AI**
- Forge wiki, AI: https://github.com/Card-Forge/forge/wiki/ai
- XMage: https://github.com/magefree/mage ; https://github.com/magefree/mage/wiki/AI-Players ; https://github.com/magefree/mage/wiki/Development-Testing-Tools
- Ward & Cowling 2009: https://doi.org/10.1109/CIG.2009.5286501 ; https://dblp.org/rec/conf/cig/WardC09.html
- Cowling, Ward & Powley 2012: https://eprints.whiterose.ac.uk/75050/
- manabot: https://github.com/loopflowstudio/manabot ; jace: https://github.com/ryansaxe/jace
- MageZero: https://github.com/WillWroble/MageZero ; FAQ: https://github.com/WillWroble/MageZero/blob/main/faq_goals.md
- Argentum Engine (fork read): https://github.com/rwaldron/argentum-engine
- MTG-Causal-RL: https://arxiv.org/abs/2605.06066
- mage-bench: https://mage-bench.pages.dev/docs/about
- Churchill, Biderman & Herrick: https://arxiv.org/abs/1904.09828

**4. Drafting**
- Ward et al.: https://arxiv.org/abs/2009.00655
- Bertram, Fürnkranz & Müller 2021: https://arxiv.org/abs/2105.11864 ; 2024: https://arxiv.org/abs/2407.05879

**5. Neighboring games**
- ByteRL, LOCM: https://arxiv.org/abs/2303.04096 ; Hearthstone: https://arxiv.org/abs/2303.05197 ; exploitability: https://arxiv.org/abs/2404.16689
- ygo-agent: https://github.com/sbl1996/ygo-agent
- pkm-cabt-ppo: https://huggingface.co/TomatoCream/pkm-cabt-ppo ; Metamon: https://arxiv.org/abs/2504.04395
- DeepNash: https://arxiv.org/abs/2206.15378 ; https://ar5iv.labs.arxiv.org/html/2206.15378
- Pluribus: https://ai.meta.com/blog/pluribus-first-ai-to-beat-pros-in-6-player-poker/
- ReBeL: https://arxiv.org/abs/2007.13544 ; Student of Games: https://arxiv.org/abs/2112.03178
- NFSP: https://arxiv.org/abs/1603.01121 ; PSRO: https://arxiv.org/abs/1711.00832
- AlphaStar: https://deepmind.google/discover/blog/alphastar-grandmaster-level-in-starcraft-ii-using-multi-agent-reinforcement-learning/
- DouZero: https://arxiv.org/abs/2106.06135
- Suphx: https://arxiv.org/abs/2003.13590 ; https://ar5iv.labs.arxiv.org/html/2003.13590

**6. Nash**
- Rudolph et al.: https://arxiv.org/abs/2502.08938
- Long et al.: https://ojs.aaai.org/index.php/AAAI/article/view/7562
- Cowling, Powley & Whitehouse, ISMCTS: https://eprints.whiterose.ac.uk/75048/

**7. Engineering**
- Godot RL Agents: https://github.com/edbeeching/godot_rl_agents ; plugin: https://github.com/edbeeching/godot_rl_agents_plugin
- Godot `OS` class: https://docs.godotengine.org/en/stable/classes/class_os.html
- Godot Native RL: https://www.godotengine.org/asset-library/asset/5358
- Local: engine ADRs 0020 and 0123, the roadmap, `addons/modmox_ai/src/`, `tools/ai/`, `content/cards/`
