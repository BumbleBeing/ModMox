# ModMox

A roguelike RPG built around a Magic-style rules engine, made in Godot 4.7.2 with GDScript.

## Layout

- `addons/modmox_rules/`: the rules engine, independent of the game ([glossary](addons/modmox_rules/GLOSSARY.md), [decisions](addons/modmox_rules/docs/adr/), [roadmap](addons/modmox_rules/docs/roadmap.md))
- `addons/modmox_ai/`: the AI Agent that plays the Villain, built on the engine ([ADR 0020](addons/modmox_rules/docs/adr/0020-ai-agents-read-their-view-and-look-ahead-on-simulation-copies.md))
- `addons/gut/`: GUT 9.7.1, the unit test framework (third party, MIT)
- `content/`: the game's Content: its cards in `cards/`, each a Card Spec (a `.card` text file written by hand; [guide](docs/card_spec_guide.pdf)), and its decks, Villains, Stages, Mods, Packs, Dilemmas, Armor, Potions and more, a folder each
- `run/`: the run around the encounters: its Stage Map, Collection, Decks, Stores, Workshops, Spoils and saving
- `ui/`: the GUI: the main menu, the encounter and every other screen, with their sprites
- `assets/`: card frames, card backs and fonts
- `tests/`: game-side tests, such as checks on the card files
- `tools/`: developer scripts
- `docs/`: the game's own [decisions](docs/adr/), the devlog list and other documents
- [GLOSSARY-MAP.md](GLOSSARY-MAP.md): how the game and engine vocabularies relate

## Running the tests

The tests run headless from the command line. Point `GODOT` at the Godot 4.7.2 executable if it is not on your `PATH` as `godot`:

```bash
GODOT=~/Desktop/Godot_v4.7.2-stable_linux.x86_64 tools/test.sh
```

This runs the whole suite in batches of about 45 s, each in a Godot process of its own, several at once (half the cores, at most 8; `--jobs=N` sets it), about 6 minutes six at a time. Files are batched by how long each took last time (`.godot/test_times.tsv`), each running process gets its own `user://` under `.godot/test_shards/`, and each run's output is kept in `.godot/test_runs/`.

- `tools/test.sh --quick` runs only the tests near what `git status` shows as changed, plus the conventions' checks. Use it while building; run the whole suite before committing.
- `tools/test.sh --serial` runs the whole suite in one process, as it used to.
- `tools/guarded.sh tools/test.sh --jobs=6` runs the suite under caps on its memory, cores and time, and refuses to start beside another test run.
- Extra GUT options run in one process and are passed through, for example `tools/test.sh -gselect=test_static_typing` to run one test script. `-gtest=res://path/to/test_x.gd` does not pick one file: it runs the whole suite in one process.

The command exits non-zero when any test fails, or when the run leaks: Godot says at exit that something was never freed (conventions, "The run ends clean").

## Static typing

Untyped declarations are compile errors in all project code except third-party addons (`project.godot`, `debug/gdscript/warnings`). The engine's and the AI's folders are explicitly included, and `test_static_typing.gd` guards that the engine's stays so.
