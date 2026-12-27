# Updates without a new download: a proposal

Proposed on 2026-12-14, for agreement. The version rule and `PatchLoader` are agreed and recorded (game ADR 0132, the roadmap's "Updates without a new download", and Release, Patch and Base Version in `GLOSSARY.md`), and `PatchLoader` is built (`run/patch_loader.gd`). The rest, how a Patch is fetched, waits for agreement here; once agreed, it moves into those documents and this file is deleted.

## What the test showed

On 2026-12-14 a copy of `demo-0.2.0` was exported with one new autoload, `PatchLoader`, which loads `user://patches/patch.pck` in its `_init()`. A patch was then exported against that build with Godot's `--export-patch`, and the exported base was run with the patch in place. The test lived in the scratchpad; the repo was not changed.

- **It works.** The patch added a primitive with a `class_name`, a card using it, the card's art, and a change to Lightning Bolt. In the exported base, the new class was in the global class list. A new script and a changed existing class that both name it compiled and ran. `ContentCards.all()` listed the new card. The card loaded by its path and by its UID, its art loaded, and Lightning Bolt dealt 5.
- **It is small.** The patch was 416 KB; the Linux build is 208 MB.
- **The executable can be the base.** A patch exported against the 0.2.0 executable was byte-for-byte the patch exported against a separate `.pck`, so no separate pack needs keeping.
- **One limit, worked around.** Godot registers `class_name` resource loaders at startup, before any autoload runs, so a loader a patch adds (as `CardSpecLoader` would be) is never registered. `PatchLoader` notes the class list before loading the patch, then registers each new class that extends `ResourceFormatLoader`. With that, a file only the new loader reads loaded too.
- **Deleted files are removed.** A card deleted since the base, along with its line in a Store Pool, was gone from the patched game: `ContentCards.all()` didn't list it and its path no longer existed. The patch marks each deleted file as removed.

## Versions: a Release, then its Patches

The user's rule (2026-12-14): a change in the last number of the version is a Patch, and a change in the middle number is a new Release.

- **A Release**, version x.y.0, is a full build: exported, pushed to itch.io, and tagged as every build is now. It is the Base Version of every Patch after it, up to the next Release.
- **A Patch**, version x.y.z with z above 0, is never pushed to itch.io as a full build. It takes x.y.0 straight to x.y.z, so it holds every change since its Release, and a player holds only the newest one.
- **itch.io holds only Releases**, so a new player downloads x.y.0 and is offered the newest Patch on first launch. The itch app installs Releases only; its installs patch themselves in the game like any other.
- **A change a Patch can't carry** (below) needs the next middle number: the next Release. `push.sh` refuses to push x.y.z if such a change was made since `demo-x.y.0`, names the change, and says to bump the middle number.
- **0.1.0 and 0.2.0 were Releases.** The first build with the updater is the next Release, 0.3.0, a full download, since 0.2.0 has no `PatchLoader`. Its players are told on Discord, as now.

## What a Patch can and can't carry

A Patch holds whatever the game's own pack holds. What Godot reads before any pack is loaded, and what lies outside the pack, needs a Release.

**A Patch can carry**, new or changed:
- **Content of every kind:** cards, Potions, Emblems and Token Definitions and their art; Villains, decks and Stages, with their Portraits, Map Backdrops and Scenery; Mods and Hexes, Armor, Dilemmas, Packs, Named Heroes, Store Pools; the Credits' roll and Art Attribution. Tested: a new card, its art and a changed card.
- **Code of every kind:** the engine and its primitives, the AI, screens, scenes and shaders, including new `class_name` classes. Tested: a new class, and an existing class changed to use it. The Key Bindings are in code (`ui/key_bindings.gd`), not in project settings, so new ones can go in a Patch too.
- **A new kind of file** with its own resource loader, as the Card Specs were, through `PatchLoader` registering it. Tested.
- **Deleting and renaming files:** a file deleted since the Release is gone in the patched game, neither listed nor found by its path. Tested with a deleted card. A rename is a deletion and an addition, so the Card Spec migration, with its 895 removed `.tres` files and its new loader, could have been a Patch.
- **Pictures, sprites, fonts and other files the export includes** (`*.txt`, `*.json`, `*.card`), the webhook addresses among them, but not the theme's font (below).
- **A change to the saved run's format** is possible, but a saved run of the older format is refused as it is now. A Patch that changes the format ends the runs its players have going, so it may be better kept to Releases.

**A Patch can't carry; it needs a Release:**
- **Project settings**, `project.godot` but its version: an autoload added or changed, the main scene, the window's size and stretch, the theme's font and its size, the game's name and its user directory's name, input actions (none today).
- **The theme's font file**, even replaced at the same path: Godot loads it before any autoload runs, and loading a pack replaces nothing already loaded (read in Godot 4.7.2's source).
- **The resource loaders and savers a `class_name` registers, and every class they name**: Godot registers them before any autoload runs. So such a loader names no other class of the game and loads what it needs by path when first used; otherwise a Patch's changes to that code, `CardSpec` and `MmCardDefinition` among it, would be ignored for the session. `CardSpecLoader` and `CardSpecSaver` were rewritten so (game ADR 0132, ADR 0130's addendum), and a test fails any loader or saver that names another class.
- **The engine:** a new Godot version or export templates, and native code (none today).
- **`PatchLoader` itself:** it runs from the executable's own pack, before any Patch is loaded.
- **Export settings** other than the file filters: texture formats, script export mode, the embedded pack.
- **Files beside the executable:** `LICENSES.txt`, so a new font or library whose license must ship there waits for a Release. Also the executable's icon and its Windows file details.

## The draft entry

- **Updates without a new download** (GLOSSARY.md: Release, Patch, Base Version; game ADR 0132): an exported build fetches each Patch of its Release, a pack of only the files changed since that Release, and plays it from its next launch, so a playtester who downloaded a zip from itch.io downloads the whole game again only for the next Release.
    - **Proposed**:
        - **Releases and Patches**, as above: x.y.0 is a full build on itch.io, x.y.z a Patch from x.y.0, built with Godot's `--export-patch` against that Release's own executable for each platform.
        - **The Base Version** is the version the player's executable was built as: `application/config/version` in its own pack, always a Release. A Patch never changes it, because Godot reads project settings before any pack is loaded.
        - **The game's version comes from the Patch.** The main menu's "Demo 0.2.0", the saved run's build, the Run Log, the reports and the Frame cache's stamp all read `application/config/version`, which a Patch can't change. With a Patch loaded, `PatchLoader` sets that setting to the Patch's version, as recorded when the Patch was installed. That leaves every reader as it is, and it keeps the Base Version for the updater.
        - **`PatchLoader`** is the first autoload and depends on no other script. It runs only in an exported playtest build. In `_init()` it loads the installed Patch, registers any resource loader the Patch adds, and sets the version. Each Release keeps its Patch in a folder of its own, `user://patches/<Base Version>/`, since every build shares the user directory: a player who unzips the next Release beside the last, and launches either, never loses the other's Patch.
        - **A Patch that breaks the game's start is skipped.** Before loading a Patch, `PatchLoader` notes in its record that it is starting, with the launch's process, and the main menu clears that note once it has opened and drawn its first frame. If the note is still there at the next launch, and the launch that left it has ended or began over a minute ago, the last start with this Patch never reached the main menu. After two such starts in a row (the user, 2026-12-14) that Patch is skipped and never downloaded again; a newer one is. One alone may be the player closing the window as it loads, so the Patch is tried once more. A second launch while the first is still starting loads the Patch as usual.
        - **Checking:** once each launch, as the main menu opens, an exported playtest build fetches the Update Manifest, with a 10-second timeout. The manifest is a small JSON file that names the newest Release, the itch.io page, and the newest Patch of that Release with each platform's file, size and SHA-256. It is signed. No connection, a timeout, an error or a bad signature changes nothing and shows nothing; the reason goes to `godot.log`.
        - **Downloading:** when the manifest names a Patch of the player's own Release newer than what they play, it downloads in the background to a `.part` file. It is checked against the manifest's size and SHA-256, then renamed into place and recorded (its Base Version, its version, its hash). The download continues into a run if one is started, and is not shown there. The new version plays from the next launch.
        - **Restarting:** if the download finishes while the main menu is open, a dialog offers Restart, which starts the game again with the same command line and quits. Otherwise the player gets the new version next time they launch.
        - **A newer Release:** when the manifest names a Release newer than the player's Base Version, the main menu tells them once per Release that it is out, with a button that opens the itch.io page. Only the newest Release's Patches are offered.
        - **Signing:** the manifest is signed with an RSA key (Godot's `Crypto` has no Ed25519), and the Patch is checked through its hash in the signed manifest. The private key lives outside the repo, at `~/.config/modmox/update_signing.key`, made once by a tool. The public key is a constant in the updater's script. A Patch is code, so an unsigned or tampered one is never installed.
        - **Pushing:** `push.sh` reads the version. For x.y.0 it pushes the full builds to itch.io as now, keeps the executables in `build/releases/x.y.0/`, and uploads a signed manifest naming the new Release. For x.y.z it checks that nothing a Patch can't carry changed since `demo-x.y.0`, then exports each platform's Patch against `build/releases/x.y.0/`, signs and uploads the manifest and the Patches, and pushes nothing to itch.io. Either way it tags `demo-<version>` and saves the devlog list, as now.
    - **The words**, proposed, to agree:
        - When a Patch has downloaded while the main menu is open, a `MenuDialog`: "Update ready" / "Demo 0.3.1 has been downloaded. Restart to play it now, or it will start next time." with `Restart` and `Later`.
        - When a newer Release is out, once per Release: "Demo 0.4.0 is out" / "This version can't update itself to it. Download the new one from itch.io." with `Open itch.io` and `Later`.
        - The main menu's version keeps its words, "Demo 0.3.1", now the Patch's version.
    - **Tests**, proposed. Each guards against a build that won't start, progress lost, or the wrong game played; none checks looks or exact words. What leaves the game (the fetch, the download, the restart and the browser) goes through a Callable that tests replace, as the reports' does:
        - (UP1) given the Base Version, the version played, the platform and a manifest, the updater does nothing, downloads the newer Patch of its own Release, or tells of a newer Release; versions compare by number (0.3.10 is after 0.3.9);
        - (UP2) a Patch is installed only if its size and SHA-256 match the manifest and the manifest's signature checks out with the game's key; with a tampered Patch, an unsigned manifest or one signed by another key, the installed Patch stays as it was and the download is deleted;
        - (UP3) a download cut off, or one that fails its check, leaves the installed Patch as it was, since only a checked `.part` file replaces it;
        - (UP4) `PatchLoader` loads the installed Patch only from the executable's own Release's folder; another Release's Patch is left alone; a resource loader the Patch adds is registered;
        - (UP5) a Patch whose last two starts in a row never reached the main menu is skipped, and its version is not downloaded again, while a newer one is;
        - (UP6) with a Patch loaded, the game's version is the Patch's everywhere it is read (the main menu, a saved run, the Run Log, the reports, the Frame cache's stamp), and the Base Version is still known to the updater;
        - (UP7) only an exported playtest build fetches the manifest or loads a Patch: the editor, the tests and a developer build never do;
        - (UP8) no connection, a timeout or an error from the host changes nothing and shows nothing;
        - (UP9) `push.sh` pushes x.y.0 as a Release and x.y.z as a Patch, and refuses a Patch when anything it can't carry changed since `demo-x.y.0`: Godot's version, project settings but the version, export settings but the filters, or `PatchLoader`.
    - **The dry run**, by hand, as milestone 20's was: Release 0.3.0 pushed, then Patch 0.3.1 with a new primitive, a new card and a changed one. 0.3.0 is installed from itch.io's zip on Linux and on Windows. It downloads 0.3.1 at the main menu, offers Restart, and starts as 0.3.1 with the new card playable. Then Release 0.4.0: the 0.3.x install tells of it, and once 0.4.0 is downloaded into the same user directory it plays 0.4.0, leaving the 0.3.1 Patch in 0.3.0's folder for the 0.3.0 install.
    - **Left out**: delta encoding (new card art, the bulk of a Patch, doesn't shrink by it); a setting to turn updates off; applying a Patch mid-run; going back to an older version; Patches for an older Release; macOS and the web.

## What only you can do

- Agree the hosting (question 1 below), then create it: the bucket or release, a public address, and upload credentials for `push.sh`.
- Put the address in `config/update_url.txt`, gitignored and carried by exports as the webhooks' files are.
- Agree the words.

## Questions for you

1. **Where the Patches and the manifest live.** I recommend a storage bucket with a public address, such as Cloudflare R2's free tier. Its address is kept out of the public repo, as the webhooks' are, though anyone with the build can find it, also as with the webhooks. The simplest alternative is GitHub Releases on `BumbleBeing/ModMox`, since `gh` is already set up. But the repo is public, so every Patch, card art included, would be downloadable by anyone, while the itch.io project is Restricted.
2. **A change to the saved run's format**: allowed in a Patch, or kept to Releases?
3. **The words** above.
