# A won run pays its gold into the Vault, kept in a Profile no build refuses

Gold still held when a run ended was worth nothing: Trial won only counted it. Milestone 32 gives it somewhere to go, the Vault, which the Bazaar will spend (milestone 35). The Vault outlives the run, and so does everything else the Profile is to hold (the Hints seen, the unlocks, the Achievements), so where it is kept is decided here with it. Agreed with the user on 2026-12-27.

## What pays in

**A won run pays in all the gold it still holds, the last Boss's Spoils included.** A run is won by closing the fifth Boss's Spoils with Continue, or by End Run (ADR 0116), so in a build with one Ready Stage a player can pay in after that Stage. A run lost, abandoned or replaced by a new one pays nothing, even one left on the fifth Boss's Spoils: until those are closed the run is not over. Statuses will raise or lower the amount once they exist (milestone 33).

**A debug run never pays in, nor does a replay of a Run Log.** A debug run says so in its saved run (`is_debug`), so that one quit and continued is still known for what it is. The field is optional and the saved run's format stays 5: a run saved before it, which pays in like any other when it is won, counts as a debug run only if it holds the Playtest Bolt, as every debug run does. A replay, a test and a run opened from the command line are given no Profile at all: only the main menu hands `RunFlow` its path, beside those of the saved run and the Run Logs.

**A run pays in once.** Paying in and deleting the saved run are two files, and the game may close between them, so the order is fixed: the Profile is written first, then the saved run is deleted, then the Run Log says the run is over. The Profile remembers which run paid in last, by the file name of its Run Log, which is unique, and how much it paid. A saved run left behind by a game that closed in between is won again and pays nothing more. If it was won with End Run the player may choose Next Stage instead, and then, won at last, it pays only what it holds beyond what it paid before, so no gold is counted twice and none is lost. One name is enough, since only one run is saved at a time.

**When the payment can't be written, the saved run is kept.** Trial won still opens, without the Vault's words, and the main menu then offers Continue, back on the Spoils, where winning the run tries again. Its Run Log holds no End Run and no end until the payment is made, so it still replays line for line.

## The Profile

**It is one JSON file, `user://profile.json`, apart from the saved run.** The two have opposite lives. A saved run is refused and deleted by a build of another format (ADR 0074), and is deleted when its run ends. The Profile is never refused and never deleted by the game, since what it holds took many runs to earn.

**So it has no format number.** A build only ever adds a field, never changes what one means, and keeps every field it does not know as it stands, so a player who goes back to an older build and forward again loses nothing.

**A damaged Profile is renamed and kept**, `profile-damaged-1.json` and so on, and a new one is started, so that it can be mended by hand. One that is there but can't be read, as when another program holds it, is not damaged: it is left alone, and nothing is written over it. The payment then fails, and the saved run is kept.

**It is written whole or not at all**, as `PatchLoader` writes its record (ADR 0132): beside its file, read back, then put in its place, the move tried again a few times. A Profile left whole beside its file, with none in its place, is put back.

## Considered options

- **Keeping the Vault in the saved run or the settings.** The saved run is deleted at every run's end, and the settings file gives its defaults when it can't be read, which would empty the Vault without a word.
- **Deleting the saved run first, then paying in.** A game that closed in between would lose the gold, which is worse than a payment that has to be recognized as made.
- **Paying in as the fifth Boss falls.** The run could still be abandoned on the Spoils, and End Run has no such moment.
- **Taking a saved run that has paid in for over**, and offering no Continue. The game would delete a saved run on the word of another file, where paying only the rest loses nothing.
- **Counting wins from before the Vault, from the Run Logs kept.** The logs may have been deleted, and hold no amount of gold.
