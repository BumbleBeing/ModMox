# A Release is downloaded whole, and each Patch of it is a pack the first autoload loads over it

A playtester who downloads the game's zip from itch.io, rather than through the itch app, downloads the whole game again for every version: 208 MB on Linux and 244 MB on Windows at 0.2.0, most of it the engine and card art that rarely change. The user asked for builds to update themselves without that download.

## Releases and Patches

**A version whose last number is 0, such as 0.3.0, is a Release; one whose last number is above 0, such as 0.3.1, is a Patch** (the user, 2026-12-14). A Release is a full build pushed to itch.io, as every build was until now. A Patch is never pushed whole: it is a pack of only the files changed since its Release, and it holds every change since that Release, so a player keeps only the newest. A change a Patch can't carry (below) needs the next Release.

**A Patch is exported with Godot's `--export-patch` against its Release's own executable**, for each platform. The Release's pack is embedded in the executable, and a patch exported against the executable came out byte for byte the patch exported against a separate pack of the same build, so nothing but the executables needs keeping.

**The Base Version is the version the player's executable was built as**: `application/config/version` in its own pack. Godot reads project settings from that pack before any other pack is loaded, so a Patch never changes it, and it always names a Release.

## PatchLoader

**`PatchLoader` (`run/patch_loader.gd`) is the first autoload, and its `_init()` loads the installed Patch** with `ProjectSettings.load_resource_pack()`. Godot loads each autoload and runs its `_init()` before it loads the next or the main scene, so the Patch is in place before any other autoload or the main scene is loaded; only the resource loaders and savers a `class_name` registers, and the project's theme with its font, come earlier (below). It is not a singleton, since a `class_name` may not share a singleton's name.

**It runs only in an exported playtest build**: one with the `template` feature, which only export templates have, and the export's `playtest` feature. The editor, the tests, the command-line tools and a developer export load no Patch.

**It names no other class of the game.** Anything a script it names would load stays the Release's for the session, since loading a pack replaces nothing Godot already holds.

**Each Release keeps its Patch in a folder of its own**, `user://patches/<Base Version>/`: the pack, `patch.pck`, beside its record, `patch.json`. Every build shares the user directory, so Releases unzipped side by side would otherwise delete each other's Patches. `PatchLoader` reads only its own Release's folder, and a record there that can't be read, or names another Release, is deleted with its pack. The record is written beside its file, `patch.json.writing`, read back, and then moved into its place; on Windows Godot removes the old record before the move, which a virus scanner holding the new file can make fail, so a record left whole beside its file with none in its place is put back.

**A Patch that breaks the game's start twice in a row is skipped** (the user, 2026-12-14). Before it loads a Patch, `PatchLoader` notes in the record that a launch with it is starting, with that launch's process id and the time. Once the main menu has opened all the way, or gone on where the command line asked, and its first frame has been drawn, the main menu clears the note; every launch opens the main menu first. What leaves the note is a start that never gets that far: a crash, a hang the player ends, or a script that won't compile. An exported release build goes on past most errors of a running script rather than stopping it, so a menu that opens wrong still clears the note. If the note is still there at the next launch and its process is no longer running, that start never reached the main menu, and it counts against the Patch. One such start alone may be the player closing the window as the game loads, or a crash that was not the Patch's, so the Patch is loaded again, with a fresh note. If that start never reaches the main menu either, the Patch is deleted, its version is recorded as one that broke a start, and the Release is played: a broken Patch costs two failed starts. A start that reaches the main menu forgives the one before it. A version recorded so is never loaded or fetched again, even if its pack could not be deleted. A Patch Godot can't load is treated the same way. One whose note can't be written is not loaded, and is kept for the next launch. A second launch while the first is still starting, its process running and its note less than a minute old, loads the Patch without blaming it; an older note, or one dated ahead of the clock, counts against the Patch as a start that never ended, since a process's id is used again after a restart. Godot's `OS.is_process_running()` knows only the game's own child processes, so whether another launch runs is read from `/proc` where there is one, as on Linux; elsewhere, as on Windows, the minute alone decides, and a broken Patch may also break the starts within a minute of each failed one.

**With a Patch loaded, the game plays the Patch's version.** The main menu, a saved run, the Run Log, the reports and the Frame cache all read `application/config/version`, so `PatchLoader` sets it to the Patch's version and keeps the Base Version in `PatchLoader.base_version`.

**A resource loader new in the Patch is registered by `PatchLoader`.** Godot registers the resource loaders a `class_name` names once, as it starts, and loading a pack registers none, so a loader the Patch adds (as the Card Specs' would have been) would be missing.

## What a Patch can't carry

**Whatever Godot loads or reads before the first autoload runs stays the Release's**, since a pack loaded later touches nothing already loaded:

- project settings, `project.godot` but its version: autoloads, the main scene, the window, the input map, the theme and its font, which `ThemeDB` loads before any autoload, even when the font file itself is changed;
- the resource loaders and savers a `class_name` registers, every class they name, and whatever they load as they are registered;
- the engine and its export templates, and native code;
- `PatchLoader` itself, and the export settings other than the file filters;
- the files beside the executable: `LICENSES.txt`, the icon and Windows' file details.

**So a resource loader or saver with a `class_name` names no class of the game but another such loader or saver, which is loaded as early, and loads nothing as it is registered.** It loads what it needs by its path inside a method, when it is first used, so that a Patch's changes to that code, and to every class it would have named, still apply: no preload, no `extends` of a path, no member variable given a value where it is declared, no inner class, and no `_init()` or `_static_init()`. `CardSpecLoader` and `CardSpecSaver`, which named `CardSpec` and `MmCardDefinition`, were rewritten so in the change that added `PatchLoader`, before Release 0.3.0, since a rewrite in a Patch could never take effect (ADR 0130's addendum): each loads `CardSpec` by its path when first used, and the saver knows a Card Definition by its class's name. A test fails any loader or saver that does otherwise. For the same reason a Patch can't move `card_spec.gd`, which `CardSpecLoader` loads by that path, or rename `MmCardDefinition`, which `CardSpecSaver` knows by that name.

**Everything else a Patch carries**, new or changed: Content of every kind and its art, the engine's and the AI's code, screens and scenes, new `class_name` classes, a new kind of file with its own loader, and deleted or renamed files other than those above. Godot marks a file deleted since the Release as removed in the patch, so a deleted card is neither listed nor found.

## How it was tested

A copy of `demo-0.2.0` with `PatchLoader` added was exported, and a patch exported against it, on 2026-12-14. The exported base loaded the patch: a new primitive with a `class_name`, a new card using it, with its art and its UID, a changed card, a changed class naming the new one, a file read by a loader only the patch held, and a deleted card all held, in a patch of 428 KB. The order of startup, what Godot loads before autoloads, and what loading a pack does and does not refresh were read from Godot 4.7.2's source.

## Not decided here

How a Patch is fetched, checked and installed (a signed manifest, the download, where Patches are hosted, the words the main menu shows, and how `push.sh` builds and uploads them) is proposed in `docs/updater_proposal.md`, and decided when it is agreed. A Release's folder is left behind when the player moves on to the next Release; whether the updater clears the folders of older Releases is decided with it.
