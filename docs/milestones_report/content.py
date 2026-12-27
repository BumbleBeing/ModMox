"""What the milestone report says: one entry for each page, read by build.py.

Summarized from addons/modmox_rules/docs/roadmap.md and checked against the code, Content and
tools in the working tree on 2026-12-26.

status: done | built | progress | planned | ongoing
  done     = marked complete (\u2705) in the roadmap, which is the user's mark
  built    = the work is in the tree, but the roadmap does not mark it complete
  progress = some of it is in the tree
  planned  = not started
  ongoing  = never finished, by design (the card track)

left items are (text, tag): the tag shows where the item stands.
since items are (text, where): what an entry left for later that has since been built, and where.
"""

# When the entries below were last checked against the repo. The cover and its source note print it.
DATE = "December 26, 2026"

PHASES = [
    ("engine", "Rules engine", "The Magic-style rules engine, test-first, one mechanic at a time."),
    ("ai", "AI and first play", "A playable Alpha subset and the AI Agent that plays it."),
    ("gui", "The GUI", "A playable encounter on screen, built game-side in sub-milestones."),
    ("tools", "Encounter and deck tools", "Emblems, Potions, the Deckbuilder and the shared Inspector."),
    ("run", "A run that can be completed", "The run's state, the Stage Map, Spoils, Mods and a whole run."),
    ("demo", "The demo", "Everything the first build shared with playtesters needed."),
    ("updates", "The demo's updates", "Built between the demo's builds and shipped in them, unnumbered."),
    ("after", "After the first build", "The Encounter Reveal, the Vault, the Custom Hero and the rest of Content."),
    ("between", "Between runs", "What lasts from one run to the next."),
    ("track", "The card track", "Cards and the primitives they need, added between milestones."),
]

M = []


def ms(**kw):
    kw.setdefault("adrs", "")
    kw.setdefault("where", "")
    kw.setdefault("cards", "")
    kw.setdefault("did", [])
    kw.setdefault("left", [])
    kw.setdefault("since", [])
    kw.setdefault("decided", [])
    kw.setdefault("note", "")
    M.append(kw)


# ---------------------------------------------------------------- engine
ms(key="1", num="1", title="Skeleton", phase="engine", status="done",
   where="addons/modmox_rules/, tools/test.sh",
   summary="The scaffolding every later milestone stands on: the rules-engine addon, a test framework, "
           "one command that runs every test headless, and static typing enforced from the first line.",
   did=["The engine addon folder, <code>addons/modmox_rules/</code>.",
        "GUT 9.7.1 as the test framework.",
        "A headless test command, <code>tools/test.sh</code>, run from the repo root.",
        "Enforced static typing across the codebase."])

ms(key="2", num="2", title="Core state", phase="engine", status="done", adrs="0006, 0008",
   summary="The nouns of an encounter: who is playing, where cards are, how an object keeps or loses its "
           "identity as it moves, and the two random streams that keep games reproducible.",
   did=["Players and zones.",
        "Game Objects with zone-change identity: an object that changes zones becomes a new object (ADR 0008).",
        "Encounter Setup.",
        "The Game RNG and a separate AI RNG (ADR 0006).",
        "Opening hands, and London mulligans with Free Mulligans."])

ms(key="3", num="3", title="Turn structure and priority", phase="engine", status="done",
   summary="The clock of the game, with no cards yet: every phase and step, priority passing back and forth, "
           "and the turn moving to the next player.",
   did=["Every phase and step of the turn.",
        "Priority passing.",
        "An empty stack.",
        "The turn passing to the next player."])

ms(key="4", num="4", title="Lands and mana", phase="engine", status="done",
   summary="The first thing a player does on their own turn: put down a land and tap it for mana.",
   did=["Playing a land.",
        "Mana abilities.",
        "The mana pool emptying between steps."])

ms(key="5", num="5", title="Casting and the stack", phase="engine", status="done",
   cards="Simple burn and draw spells",
   summary="Spells arrive. Costs are paid, targets are chosen, and spells resolve from the stack, or fizzle "
           "when their targets become illegal. The first real cards are burn and draw.",
   did=["Costs, Values, Filters and targets.",
        "Resolution, and spells fizzling when their targets become illegal.",
        "The first real cards: simple burn and draw spells.",
        "Color, derived from the mana cost (CR 202.2).",
        "A characteristics query that works on a Run Card outside any encounter, so deck and reward "
        "screens choose the same card frame as the battlefield."],
   since=[("Casting a spell while another spell or ability resolves", "on the card track (ADR 0104)")])

ms(key="6", num="6", title="Creatures and combat", phase="engine", status="done",
   cards="Grizzly Bears, Hill Giant, Elvish Archers",
   summary="Permanents that fight. Creatures are cast, wait out summoning sickness, attack and block, and "
           "deal combat damage, including first strike, double strike and trample.",
   did=["Permanent spells, including flash.",
        "Power and toughness, and summoning sickness.",
        "Declaring attackers and blockers.",
        "Combat damage divided freely among blockers.",
        "First strike, double strike and trample.",
        "The first creatures: Grizzly Bears, Hill Giant and Elvish Archers."])

ms(key="7", num="7", title="State-based actions", phase="engine", status="done",
   summary="How things die and how an encounter ends: lethal damage, zero toughness, zero life, an empty "
           "library, and conceding.",
   did=["Creatures dying from lethal damage or 0 toughness.",
        "Players losing at 0 life, or after drawing from an empty library.",
        "The end of an encounter as a win or a draw.",
        "Conceding."])

ms(key="8", num="8", title="Triggered abilities", phase="engine", status="done", adrs="0017",
   cards="Ankh of Mishra, Howling Mine, Ivory Tower",
   summary="Abilities that fire on their own. Triggers for steps, zone changes and casting, batches of "
           "simultaneous events, and APNAP ordering, with the first artifacts.",
   did=["Beginning-of-step, zone-change (enters, dies, put into a graveyard) and spell-cast triggers.",
        "Intervening “if” clauses.",
        "Batches of simultaneous events, with triggers that look back or forward (ADR 0017).",
        "Last-known information.",
        "APNAP stacking, each player ordering their own triggers.",
        "Emblems in the command zone.",
        "The cleanup step's extra priority (CR 514.3a)."],
   left=[("State triggers.", "on demand"),
         ("Damage triggers other than for combat damage dealt to a player.", "on demand"),
         ("Triggered abilities that work from exile or the library.", "on demand")],
   since=[("“You may” on resolution", "on the card track (ADR 0057)"),
          ("Paying costs during resolution", "on the card track (ADR 0061)"),
          ("Attack and block triggers", "on the card track (ADR 0017's addenda)"),
          ("“Whenever this creature deals combat damage to a player”", "on the card track"),
          ("Reflexive triggers", "on the card track (ADR 0088)"),
          ("Delayed triggers", "on the card track (ADR 0103)"),
          ("Triggers from a graveyard, and a spell's own from the stack", "on the card track (ADRs 0094, 0083)")])

ms(key="9", num="9", title="Static abilities and layers", phase="engine", status="done", adrs="0018",
   cards="Giant Growth, Serra Angel, Giant Spider, Wall of Stone, Keldon Warlord",
   summary="Continuous effects. The layer engine for abilities and power and toughness, “until end of "
           "turn” effects, characteristic-defining abilities and the first evergreen keywords.",
   did=["The layer engine (ADR 0018), with abilities (layer 6) and power and toughness (layers 7a–7c).",
        "Static abilities with continuous effects, and “until end of turn” effects from spells.",
        "Characteristic-defining abilities.",
        "Flying, reach, vigilance, haste, deathtouch and defender.",
        "Blocking additional attackers, damage that stays through cleanup, and additional land plays.",
        "Crusade was built here and later removed from Content."],
   left=[("Text-changing effects (layer 3), and dependencies between effects.", "on demand"),
         ("Setting a land's subtype.", "on demand"),
         ("Landwalk.", "on demand"),
         ("“Until your next turn”.", "on demand")],
   since=[("Protection", "in milestone 10"),
          ("Copies, control, types and colors (layers 1, 2, 4 and 5)", "on the card track"),
          ("Equipment and Auras", "on the card track (ADRs 0041, 0064)"),
          ("Counters: +1/+1, -1/-1 and stun", "on the card track (ADRs 0018, 0107)"),
          ("“For as long as you control” and “for the encounter”", "on the card track (ADRs 0109, 0091)")])

ms(key="10", num="10", title="Replacement and prevention effects", phase="engine", status="done", adrs="0019",
   cards="Fog, Samite Healer, White Knight, Black Knight, Drudge Skeletons, Terror",
   summary="Effects that change events before they happen. Effects propose batches instead of performing "
           "them, and the affected player orders competing replacements only when the order matters.",
   did=["Replacement and prevention applied to events before they happen (ADR 0019).",
        "The affected player chooses the order only when it matters; batches stop for that choice and carry on.",
        "Damage to several recipients is dealt at once.",
        "Prevention for the rest of the turn, and “next N damage” shields.",
        "Regeneration shields, destroy effects and “can't be regenerated”.",
        "Protection (damage, blocking and targeting) and indestructible.",
        "Mana in activated abilities' costs."],
   left=[("Self-replacement effects.", "on demand"),
         ("“The next time a source of your choice” (Circle of Protection).", "on demand"),
         ("Redirection (Veteran Bodyguard).", "on demand"),
         ("“Can't be regenerated this turn”.", "on demand")],
   since=[("Replacing draws", "on the card track (ADR 0097)"),
          ("Protection from enchanting", "on the card track (ADR 0064)"),
          ("Mana abilities with mana in their cost", "on the card track (ADR 0122)")])

# ---------------------------------------------------------------- ai
ms(key="11", num="11", title="First playable Alpha subset", phase="ai", status="done", adrs="0020",
   where="addons/modmox_ai/, content/decks/",
   cards="Shivan Dragon, Frozen Shade, Goblin Balloon Brigade, Uthden Troll, Llanowar Elves, "
         "Prodigal Sorcerer, Shatter and nine vanilla creatures",
   summary="The first complete game: a Hero against a simple AI Agent, in its own addon. Three 40-card "
           "decks, and an engine interface the AI and, later, the GUI both drive.",
   did=["The Agent interface and the Encounter Driver.",
        "Simulation Copies: hidden cards re-dealt, the Game RNG reseeded, no undo barriers.",
        "Graveyards in the Player View.",
        "The AI addon: a clean-room adaptation of Forge's design, with one policy per decision kind.",
        "One-step simulation weighed against passing, a Board Evaluator, and a Combat Oracle under "
        "reimplemented attack and block planners.",
        "Timing Tags derived from card effects, a payment planner and moddable AI Profiles.",
        "A benchmark put Rollouts at about 16 ms, so Monte Carlo stays in GDScript.",
        "Three 40-card decks in <code>content/decks/</code>."],
   left=[("Whether a Villain should know the Hero's decklist.", "open question")],
   since=[("What a drawn encounter means for the run (a draw costs a Heart)", "in the second milestone 16")],
   note="It opened with three decks. Content now holds twelve.")

ms(key="12", num="12", title="A stronger AI", phase="ai", status="done", adrs="0020",
   summary="Flat Monte Carlo on priority decisions, on top of milestone 11's heuristics, with difficulty "
           "levels and AI-against-AI Tournaments. Marked complete with its strength gate not met.",
   did=["Flat Monte Carlo: the one-step pick, passing and the best other plays rolled out through the next "
        "turn on the same re-dealt worlds.",
        "<code>AiDifficulty</code>: Easy was milestone 11's AI, Normal searches 4 × 4, Hard 4 × 12. "
        "An AI Profile can scale it.",
        "AI-against-AI Tournaments to measure and tune settings. Villains never concede.",
        "A Normal decision takes a median of 358 ms.",
        "Later fixes: the Agent stopped activating abilities for nothing (during 13), and Normal and Hard "
        "stopped playing a land into their own Ankh of Mishra at low life (before 17).",
        "Since the demo's updates, Easy is Normal's judgment without Rollouts (ADR 0020's addendum). A run "
        "plays at Easy."],
   left=[("AI strength: Normal scored 52.5% against Easy, which is not significant, so the gate was not met. "
          "It has not been measured again since Easy changed.", "deferred"),
         ("Rolling out attack alternatives, the likeliest next step, since combat decides most games and is "
          "the same at every level.", "deferred")],
   since=[("Tournaments of a fixed number of seeds, replaced by a sequential test",
           "in the demo's updates (ADR 0123)")])

# ---------------------------------------------------------------- gui
ms(key="13", num="13", title="The GUI", phase="gui", status="done", adrs="0021–0023, 0027, 0030–0035, 0066",
   where="ui/",
   summary="A playable encounter on screen, Hero against an AI Villain, built game-side in sub-milestones. "
           "Each had its own design round, a throwaway prototype the user signed off on, then test-first code. "
           "Milestone 13 closed with 13i. 13j and 13k are refactors added after, and 13l overhauled the Info Panel.",
   did=[],  # drawn as the sub-milestone list
   left=[("Whether a Villain should know the Hero's decklist.", "open question")],
   since=[("What a drawn encounter means for the run", "in the second milestone 16")])

SUBS = []


def sub(**kw):
    kw.setdefault("adrs", "")
    kw.setdefault("where", "")
    kw.setdefault("left", [])
    kw.setdefault("since", [])
    kw.setdefault("note", "")
    kw["phase"] = "gui"
    kw["cards"] = kw.get("cards", "")
    kw["decided"] = []
    SUBS.append(kw)


sub(key="13a", num="13a", title="Card faces", status="done", where="ui/cards/, content/art/",
    summary="Every card drawn from a <code>CardLook</code>: full Card Faces and compact Battlefield Faces, "
            "frames baked from CardConjurer layers, text pinned to its box, and first-printing art.",
    did=["Card Faces and Battlefield Faces drawn only from a <code>CardLook</code>, made from printed "
         "characteristics or a Player View.",
         "Frames worked out as a FrameSpec of layers and baked on the CPU from the CardConjurer frames, cached by key.",
         "Text pinned to its box in TeX Gyre Schola; rules text wraps with inline symbols and scrolls rather "
         "than shrinking past three quarters.",
         "Battlefield Faces: 110% as wide as tall, a 1.6× P/T box tinted for changes, and Keyword Chips with "
         "16 × 16 Keyword Icons. Tapped faces turn and darken.",
         "Art from Scryfall via <code>tools/art/fetch_art.gd</code>, with credits and focus points set in the card gallery.",
         "Colored artifacts drawn in their colors' frame inside the artifact's silver border."],
    since=[("Rules text generated from abilities", "in 13d-1")])

sub(key="13b", num="13b", title="Graybox layout", status="done", adrs="0021", where="ui/encounter/, ui/menu/",
    summary="Every Region of the Encounter Screen, drawn with real faces from a live encounter. The Encounter "
            "Presenter owns the engine; nothing else in <code>ui/</code> may mention it.",
    did=["The Encounter Presenter runs the Villain on a worker thread and hands the screen snapshots (ADR 0021).",
         "<code>EncounterLayout</code> works out every Region from the screen's size (1920 × 1080).",
         "The Stack Window and Emblems windows on a shared <code>ZoneWindow</code> shell.",
         "A Debug Decision Panel answering all twelve decision kinds, and the Glow marking what can be chosen.",
         "Auto-pass, step stops, and a six-button mana pool.",
         "A main menu, a temporary start form, and <code>-- --hero= --villain= --seed=</code>.",
         "Battlefield rows grouping creatures and other permanents, scrolling sideways with arrows.",
         "Engine: <code>MmEngine.run_card()</code>, exiled cards in the Player View."],
    left=[("Whether a Villain should know the Hero's decklist.", "open question")],
    since=[("What a drawn encounter means for the run", "in the second milestone 16")])

sub(key="13c-1", num="13c-1", title="Battlefield: permanents, mana and targets", status="done", adrs="0022",
    summary="The Hero clicks things. <code>DecisionClicks</code> works out what a click on each object answers, "
            "and three decision kinds leave the Debug Decision Panel.",
    did=["<code>DecisionClicks</code> and a <code>ClickCatcher</code> that brightens what answers under the cursor.",
         "Activating abilities, paying mana and choosing targets by clicking.",
         "The Option Menu where a permanent offers more than one thing.",
         "The Info Panel: a prompt for every decision, Cancel, and why an answer was refused.",
         "The Pause Menu on Escape (Resume, Concede, Settings, Quit).",
         "Hand layout, grouped lands of one name, and evenly spaced piles."],
    since=[("Paying mana automatically", "in 13e-3"), ("Real ability text in the Option Menu", "in 13d-1"),
           ("A key for Cancel", "in 13g")])

sub(key="13c-2", num="13c-2", title="Battlefield: combat", status="done", adrs="0022",
    summary="Attacking, blocking and dividing damage by clicking, built up in a <code>CombatSelection</code> "
            "that the Pass Button confirms and undo takes back one click at a time.",
    did=["A <code>CombatSelection</code> kept outside the redrawn nodes, confirmed by the Pass Button.",
         "Attackers chosen by clicking; “Declare All” in the Info Panel.",
         "Blockers picked up and paired with a click each, joined by Block Lines.",
         "Damage divided with a Damage Stepper, from a default split that kills as many as it can.",
         "The Villain's combat drawn the same way; the ATTACKING and BLOCKING tags are gone."],
    since=[("Showing marked damage", "in 13d-2"), ("Animating creatures as they change places", "in 13d-2")])

sub(key="13d-1", num="13d-1", title="The Stack Window", status="done", adrs="0022, 0023",
    cards="Counterspell",
    summary="The stack is read and answered in its own window, Counterspell joins the game, and rules text is "
            "generated from abilities everywhere.",
    did=["Engine: <code>TargetRequirement.among</code> for spells on the stack, and <code>CounterEffect</code>.",
         "The Agent gains a counter Timing Tag; two Counterspells join <code>blue_red</code>.",
         "<code>AbilityText</code> generates rules text, printed on Card Faces and in the Option Menu.",
         "Stack entries with Stack Colors, Stack Marks for source and targets, and targeting arrows.",
         "Trigger Order for ordering triggers, and a window for choosing between replacement effects."],
    since=[("Dragging to reorder triggers", "in 13e-2"), ("The graveyard glow and countering abilities", "in 13f")])

sub(key="13d-2", num="13d-2", title="Pacing and Face Motion", status="done", adrs="0027",
    summary="The game can be followed: the Villain's answers are paced, permanents ease between places, and "
            "cards fly between zones, all scaled by a Game Speed.",
    did=["Pacing: 500 ms after an action, 270 ms after tapping for mana (200 ms now), with thinking counted toward the wait.",
         "<code>FaceMotion</code> eases each permanent to its new place, size and turn; arrivals fade in, leavers fade out.",
         "Damage Chips show damage marked on a creature.",
         "Card Flights: a card that changes zones flies there in 0.35 s, turning into the face it lands as.",
         "Game Speed (Slow, Normal, Fast, Blazing) on the Pause Menu's settings page, kept in <code>user://settings.cfg</code>."],
    since=[("Dealing and mulligans through the air", "in 13e-5")])

sub(key="13e-1", num="13e-1", title="Playing from the hand", status="done", adrs="0022",
    summary="Cards are cast, or played as lands, by dragging them out of the hand or double-clicking them.",
    did=["A press becomes a drag after three pixels; the Drag Card follows the cursor above everything.",
         "The hand makes room for a held card; above the strip, playable cards glow brighter and the Info "
         "Panel reads “Release to cast …”.",
         "Cards that can't be played go back without a word.",
         "Cards with several ways to be played wait while the Option Menu asks which.",
         "The Hand Order kept by Card Identity, so a canceled cast or an undo puts a card back where it was.",
         "Casting and playing a land left the Debug Decision Panel."])

sub(key="13e-2", num="13e-2", title="The opening hand and choosing cards", status="done", adrs="0030, 0022",
    summary="Every decision has an input of its own, and the Debug Decision Panel is deleted.",
    did=["The opening-hand overlay: play or draw, keep or mulligan, and cards to the bottom.",
         "Engine: a decision says whether its chooser was picked at random and whether the next mulligan is "
         "free; <code>KeepOrMulliganEvent</code>.",
         "Discards chosen in the hand's strip with <code>CardPicks</code>.",
         "Triggers dragged into order in a <code>TriggerList</code>.",
         "<code>DecisionInputs</code>, and a test that fails when the engine gains a decision kind with no input."],
    left=[("A list of triggers that scrolls by itself.", "unscheduled")],
    since=[("Cards flying between zones", "in 13d-2")])

sub(key="13e-3", num="13e-3", title="Paying mana automatically", status="done", adrs="0031",
    summary="With Auto-tap on, the presenter pays the Hero's mana costs as the Villain's Agent would, and "
            "the Tap Preview shows in advance exactly what will be tapped.",
    did=["Auto-tap pays for spells and abilities using <code>AiPaymentPlanner</code>, which now taps a land "
         "before a creature for a colored symbol.",
         "Pool mana is spent first; the Hold Key pays by hand.",
         "Taps are shown one at a time with “Paying for …” in the Info Panel; Cancel takes the cast back.",
         "The Tap Preview: hovering a card, ability or menu row keeps the Glow only on what would be tapped.",
         "An Auto-tapping box on the Pause Menu's settings page."])

sub(key="13e-4", num="13e-4", title="Yield Turn", status="done", adrs="0021",
    summary="The auto-pass box becomes Yield Turn, which passes every priority for the rest of the turn.",
    did=["Yield Turn passes stops and the Villain's spells alike, and ends when the next turn begins.",
         "Attackers, blockers and other non-priority choices are still asked.",
         "Auto-pass moved to the Pause Menu's settings page.",
         "The Hold Key (Ctrl) stops every pass made for the Hero while it is down."])

sub(key="13e-5", num="13e-5", title="The opening hand moves", status="done", adrs="0030",
    summary="The opening hand is dealt, mulliganed and put away through the air, and its buttons are painted.",
    did=["A new hand is dealt a card at a time, turning face up; a mulliganed hand flies back first.",
         "Cards put on the bottom slide to the library while the row closes up.",
         "The hand flies down to its strip as the first turn begins; moves kept in <code>OpeningMotion</code>.",
         "<code>ButtonShading</code>: rounded, rimmed, shadowed buttons in Keep blue, Mulligan orange and Confirm green.",
         "A polish pass: an 80% scrim and a bold heading on a dark plate."])

sub(key="13f", num="13f", title="Zone viewers", status="done", adrs="0032, engine 0014",
    cards="Raise Dead, Stifle",
    summary="Every pile opens a Zone Window. Players get names, Raise Dead targets a graveyard and Stifle "
            "counters an ability.",
    did=["Graveyards and exiles as wrapping grids; libraries as one row, with card backs for unknown cards.",
         "Engine: which players know a card in a library, and each library in the Player View.",
         "Player names, from the start form or <code>--hero-name=</code> and <code>--villain-name=</code>.",
         "Target requirements for cards in graveyards and abilities on the stack.",
         "Raise Dead: the pile glows, the window opens by itself, and the target is clicked there.",
         "Stifle, the first card outside Alpha, in <code>content/cards/scourge/</code>."],
    since=[("The Agent using what it knows of its own library", "on the card track (ADR 0054)"),
           ("Activating an Emblem's ability from its window", "in milestone 14"),
           ("Activating an ability from a graveyard", "on the card track (ADR 0094)")])

sub(key="13g", num="13g", title="The sidebar", status="done", adrs="0034",
    summary="Player panels with pixel Portraits, a priority Glow, a dedicated Pass Button and rebindable keys.",
    did=["32 × 32 Portraits drawn six times over with hard edges, with the life total in the corner.",
         "A pale Glow round the panel of the player with priority; the current step glows.",
         "The Pass Button over the Info Panel, naming its key (“Pass Priority [SPACE]”).",
         "A Potions button, then Undo over Yield Turn.",
         "Four Key Bindings on a Controls Page: pass, undo, cancel and hold priority."],
    left=[("Choosing a Portrait, for a Custom Hero.", "milestone 33")],
    since=[("Potions themselves", "in milestone 14"),
           ("More Portraits, one with each Named Hero", "in milestone 22"),
           ("More Key Bindings: ten of them now", "in 13l and the demo's updates")])

sub(key="13h", num="13h", title="The Inspector", status="done", adrs="0033",
    summary="A right-click pins a card and the Inspector shows it in full in the sidebar's place.",
    did=["The Card Face with a Rarity glow, and a View Original button for the Card Definition.",
         "A State List (summoning sickness, damage, effects and shields with their sources) and a Reminder per keyword.",
         "Pinning by right-click on the battlefield, hand, stack, Emblems, pile windows and opening hand.",
         "Rarity added to the Card Definition, from each card's first printing.",
         "Hover-to-inspect was built first and dropped as too busy (A472)."],
    left=[("Reminders for terms that are not keywords.", "unscheduled")],
    since=[("Counters and attachments in the State List", "on the card track (ADRs 0018, 0041)"),
           ("Mythic cards", "on the card track"),
           ("Showing the hovered card, after a moment's stay", "for 0.2.0 (ADR 0033)")])

sub(key="13i", num="13i", title="Stage backdrops", status="done", adrs="0035",
    summary="A 320 × 180 Backdrop behind the Encounter Screen, one per color plus plain, and the game "
            "always drawn at 16:9.",
    did=["Six Backdrops: <code>plain</code> and one per color, drawn six times over with hard edges.",
         "Shader placeholders until art arrives (horizon, sea, marsh, peaks, canopy).",
         "A 55% slate dim layer keeps faces and labels readable.",
         "The stretch aspect is <code>keep</code>. The window is now a whole multiple of a Backdrop, or fullscreen (ADR 0111).",
         "Zone Plates behind each battlefield row and pile."],
    left=[("The user's own art for the five colors, which still show the placeholders.", "user to supply"),
          ("A Backdrop for each Tier.", "unscheduled"),
          ("Motion in Backdrops.", "unscheduled")],
    since=[("A Stage setting the Backdrop", "in milestone 17")])

sub(key="13j", num="13j", title="The Hand Strip", status="done", adrs="0027",
    where="ui/encounter/hand_strip.gd",
    summary="A refactor: the Hero's hand moves into a module of its own, and the game plays exactly as before.",
    did=["The Hand Strip, fed a <code>HandShow</code> from every snapshot, knows nothing of the presenter.",
         "It keeps the Hand Order and the Drag Card, and reports what the Hero did.",
         "Flights, the Inspector, the Tap Preview and the overlay ask it where cards are.",
         "<code>test_hand_strip.gd</code> drives it with no engine.",
         "After: hands of seven or more stopped jumping under the cursor (worst move 70 px → 3 px)."])

sub(key="13k", num="13k", title="The Flight Layer", status="done", adrs="0027",
    where="ui/encounter/flight_layer.gd",
    summary="A refactor: Card Flights leave the Encounter Screen for a module of their own, and the game plays "
            "exactly as before.",
    did=["The Flight Layer keeps routes and Flight Cards, with <code>CardFlights</code> as its timing.",
         "<code>show(previous, next, redraw)</code> reads where a card was before the board is rebuilt.",
         "It asks the screen one question: <code>place_of(route, is_landing)</code>.",
         "The Hand Strip and Villain card backs ask it what is still in the air.",
         "<code>test_flight_layer.gd</code> drives it from made-up zone changes with no engine.",
         "Built test-first, the suite green after each step."])

sub(key="13l", num="13l", title="The Info Panel overhaul", status="done", adrs="0066, changing parts of 0060 and 0063",
    where="ui/encounter/info_panel.gd",
    summary="Decisions made in the Info Panel are easier to read and to press, and one steel frame edges the "
            "game's buttons. Built test-first from a prototype the user signed off as shown.",
    did=["The Pass Button at the right end of the hand's strip, and a wider Info Panel at its left end.",
         "An answer was selected first and given with the Pass Button; a click now gives it at once, unless an X is asked.",
         "The Answer Row at the panel's foot: a question's answers as two halves, or one action, Cancel or “Declare All”.",
         "The steel frame on every button of the Encounter Screen, then on the game's others, all but the "
         "deckbuilder's filter bar.",
         "The Pass Button flashes once as it becomes pressable, and the panel when a new question arrives.",
         "Four more Key Bindings: Previous answer, Next answer, Raise X and Lower X."],
    left=[("The text of buttons is sometimes distorted and choppy, and is not yet looked into.", "unscheduled")])

# ---------------------------------------------------------------- tools
ms(key="14", num="14", title="Activatable Emblems and Potions", phase="tools", status="done",
   adrs="engine 0036; game 0032, 0033",
   where="content/emblems/, content/potions/",
   cards="Diviner's Boon, Electromancer's Boon, Big Gulp (then a mock Potion)",
   summary="Activating abilities from the command zone. Emblems are never used up; a Potion is gone once "
           "used. Built engine-first, then a signed-off prototype, then the GUI.",
   did=["Engine: Emblem abilities offered, paid for and put on the stack like a permanent's, so Stifle counters them.",
        "Activation Restrictions: “only once each game” and “only as a sorcery”, with Spent abilities marked.",
        "Potions: command-zone objects whose cost uses them up, gone even if countered.",
        "The Boons, and Big Gulp, a mock Potion (“Target creature gets +2/+2 until end of turn.”).",
        "GUI: usable entries glow and take a click; Spent abilities are gray and “(used)”.",
        "Emblems and Potions buttons with three states each; Potion Icons and an Emblem Face in the Inspector.",
        "A pre-close review fixed three edge-case faults, each with a test."],
   left=[("A rule for the Agent to save a once-a-game ability or a Potion for a better moment.", "unscheduled")],
   since=[("Items held between encounters, so a used Potion is gone from the Satchel", "in milestone 24"),
          ("Big Gulp as a real Potion, with eight more beside it", "in milestone 24"),
          ("A picture for every Emblem, and the Emblem Face without its border", "for the demo (ADR 0112)")])

ms(key="15", num="15", title="The Deckbuilder", phase="tools", status="done", adrs="0028, 0029, 0037",
   where="ui/deckbuilder/",
   summary="The screen where the Hero builds Decks from their Collection, applies Mods and adds basic lands. "
           "Closed on the user's sign-off of an eight-step prototype; the production port followed in milestone 16.",
   did=["A Working Deck class with no nodes, so the screen only draws it and reports input.",
        "Inspector, scrolling Collection grid, eight free-pile deck columns and a top bar with land buttons and zoom.",
        "Dragging, double-clicking, right-click selection and a filter bar after MTG Arena's.",
        "Mod Slots on every face, and the Modify Window for applying a Mod, both since taken out.",
        "Step eight after review: the inspector's panels, modifiable basic lands and Modded Names.",
        "A dark maroon workbench look, kept in <code>DeckbuilderLook</code>."],
   decided=["Decks have no maximum size and no copy limit; an illegal Deck can be saved, not played.",
            "Legality is enforced only by the Deckbox's Start button (ADR 0037).",
            "A sold or lost Run Card drops out of every saved Deck."],
   left=[("The Hall of Fame.", "milestone 38")],
   since=[("The production port, Deckbox screen and Run Card identity", "in the second milestone 16"),
          ("The rarity filter and keys from Key Bindings", "in the second milestone 16"),
          ("The encounter Inspector in the deckbuilder's layout", "in the first milestone 16"),
          ("The naming rules for Modded Names", "in the second milestone 18"),
          ("Real Mods", "in milestone 25"),
          ("Applying a Mod, now from its entry in the Satchel", "for 0.2.0 (ADR 0029)")])

ms(key="16i", num="16", title="The Inspector's layout", phase="tools", status="done", adrs="0033",
   summary="The encounter's Inspector laid out as the deckbuilder's, both built from the same parts in "
           "<code>ui/</code>. Built test-first and closed on the user's sign-off of pictures.",
   did=["View Original and Reminders side by side, over two equal bordered panels: Card Text and State Information.",
        "State Information entries on darker plates with centered, bold, underlined titles.",
        "Panels and buttons Dither Shaded; backings and plates stay flat.",
        "View Original changes only the face; the panels stay those of the thing as it is now.",
        "Emblems and Potions get their own layout, with one Card Text panel.",
        "A <code>SymbolLabel</code> spaces symbols in interface text.",
        "Its tests cover encounter cards, the deckbuilder, Emblems and Potions."],
   note="The roadmap numbers two milestones 16. This is the first, the last of the encounter work.")

# ---------------------------------------------------------------- run
ms(key="16r", num="16", title="The run and the Deckbox", phase="run", status="done", adrs="0025, 0028, 0037",
   where="run/, ui/deckbuilder/",
   summary="The run's state, the deckbuilder ported into production code, and the Deckbox screen, with a "
           "debug run that plays one encounter after another.",
   did=["The port: the deckbuilder moved, not rewritten, into <code>ui/deckbuilder/</code> and <code>run/</code>.",
        "The run: one data object holding the Run Seed, Collection, Deckbox, Hearts (three) and gold.",
        "Run Card identities counting up from 1, never reused; a Deck stores identities only.",
        "The Deckbox: a list of Decks, an Active Deck star, and New, Edit, Duplicate, Set Active and Delete.",
        "The encounter built from the Active Deck's Run Cards, with fresh basic lands.",
        "Start Run (debug): a Villain per encounter; a loss costs a Heart, the last ends the run.",
        "The Divider between Collection and deck columns, dragged to trade height."],
   decided=["A draw costs a Heart, as a loss does.",
            "New Deck joins the Deckbox only when saved; Exit returns to the Deckbox.",
            "In a run, the encounter's end banner has one button: Continue."],
   since=[("Something to spend the gold on", "in milestone 24")],
   note="The roadmap numbers two milestones 16. This is the second, the first of the run.")

ms(key="17", num="17", title="The Stage Map", phase="run", status="done",
   adrs="0024, 0025, 0026, 0037, 0038", where="run/, ui/stage_map/, content/stages/, content/villains/",
   cards="Playtest Bolt (debug Emblem)",
   summary="The stage map generator in production code and the Stage Map screen with its Run Bar. Stages and "
           "Villains become Content.",
   did=["The generator ported into <code>run/</code>, with fast tests for ADR 0026's rules and a slow soak.",
        "Villains and five placeholder Stages as Content; White became Kitty Keep, where debug runs begin.",
        "Moving one link at a time along a Path; encounters must be played before moving on.",
        "The screen: framed rows, a gliding Portrait, glowing reachable Nodes and lit links.",
        "The Boss's Node as 32 × 32 pixel art, and a Stage Intro.",
        "The Run Bar: Stage and Tier, Hearts, gold, Satchel (inert at first) and Deckbox.",
        "Map Backdrops (ADR 0038), Node halos, and the Hangtime on the stack.",
        "Scenery: seeded pieces placed by each Stage's rules."],
   left=[("Scenery's creatures wandering the map, not just animating in place.", "unscheduled")],
   since=[("The rest of the map, seen by looking along the Stage in place of a Map View",
           "in the demo's updates (ADR 0121)"),
          ("The Satchel button", "in milestone 24"),
          ("The Chaos Node, which acted as a Start Node until then", "in milestone 27")])

ms(key="18s", num="18", title="Spoils", phase="run", status="done", adrs="0039",
   where="run/spoils_roll.gd, ui/spoils/",
   summary="A won encounter pays gold and cards drawn at random from the Villain's deck, by Rank and Tier, "
           "on a screen of its own.",
   did=["Only a win pays. Spoils are rolled when the win is recorded and taken whole.",
        "Cards: Lesser 1, 2 or 3 at 60, 30 and 10%, Elite at 40, 40 and 20%, Boss 2 or 3 at 50% each.",
        "Cards drawn evenly from the Tier's setup, never basic lands, no copy twice.",
        "Gold by Rank, each Tier past the first adding half of Tier 1's.",
        "Gold and cards each from a stream of their own of the Run Seed.",
        "The screen: the gold counting up and the cards dealt in one by one at the Game Speed, then Continue.",
        "A <code>--spoils</code> debug flag, honoring <code>--screenshot=</code>."],
   left=[("A “new” marker on cards won since the deckbuilder was last opened.", "unscheduled"),
         ("The Spoils only one Villain gives, for Villains other than The Doppelganger.", "demo updates")],
   since=[("Items in Spoils", "in milestone 24"),
          ("Gold tuned against the Store: Lesser 15–30, Elite 35–55, Boss 85–130", "in milestone 24")],
   note="The roadmap numbers two milestones 18. This is the first.")

ms(key="18m", num="18", title="What a Mod is", phase="run", status="done", adrs="0029",
   where="run/mod.gd, run/modded_name.gd, ui/cards/mod_text.gd",
   summary="A Mod reshaped to its agreed fields before the Workshop and the Spoils hand any out. Built "
           "test-first with no prototype, since nothing new is drawn.",
   did=["A Mod holds a name, whether it is a Hex, a Rarity up to Unique, an Augmentation, a Mod Cost and the card "
        "types it accepts.",
        "<code>Mod.problems()</code> checks its shape; a Mod may be once per card, or have a rule of its own.",
        "Engine: Modifications that add mana to a card's cost, power and toughness, or any ability.",
        "<code>ModdedName</code> builds the name of a card with Mods.",
        "<code>ModText</code> writes a Mod's words from what it does, in place of a hand-written description."],
   left=[("Additional costs as Mod Costs, beyond mana.", "unscheduled")],
   since=[("Mods as Content, in <code>content/mods/</code>", "in milestone 25"),
          ("Spoils, Workshops and Troves handing them out", "in milestones 24 to 26"),
          ("Unique Mods", "in milestone 27")],
   note="The roadmap numbers two milestones 18. This is the second.")

ms(key="19", num="19", title="A whole run", phase="run", status="done", adrs="0024, 0025",
   where="run/run.gd, ui/run_end/, ui/credits/",
   summary="A run that can be completed, start to finish: five Tiers, a Stage for each, and an ending either way.",
   did=["Five Tiers in order, each Stage rolled from the Run Seed among the colors not yet played.",
        "Hearts, gold, the Collection, the Deckbox and the Mods held carry from Stage to Stage.",
        "The Tier Track on the Stage Intro: five medallions, one for each Tier.",
        "Run Won, “Trial won”: the Stages beaten, the gold still held and the Hearts left.",
        "Run Lost, “Trial lost”: the Villain that took the last Heart, and where.",
        "The Credits, rolled from <code>content/credits/credits.txt</code>, and Art Attribution.",
        "Twenty placeholder Stages for Tiers 2 to 5, so that a run could be walked to its end.",
        "Debug flags: <code>--tier=</code>, <code>--run-won</code>, <code>--run-lost</code> and <code>--credits</code>."],
   left=[("Real Stages for Tiers 2 to 5.", "milestone 34"),
         ("The gold left at the end of a won run, into the Vault.", "milestone 32"),
         ("The winning Deck in the Hall of Fame.", "milestone 38")],
   since=[("The Credits on the main menu, and no longer after Run Won", "in milestone 29")])

# ---------------------------------------------------------------- the demo
ms(key="20", num="20", title="An export dry run", phase="demo", status="done",
   where="tools/export/, export_presets.cfg",
   summary="The game exported and shared the way the demo would be, before anything else was built for it, so "
           "that packaging surprises turned up while they were cheap.",
   did=["Export presets for Linux and Windows, each one file with the game inside.",
        "A <code>playtest</code> feature that leaves the developer entries off the main menu.",
        "The version on the main menu, which the baked frames are also cached by.",
        "Saves, settings and logs in a user directory named ModMox.",
        "<code>export.sh</code> builds both, <code>smoke.sh</code> checks a build runs, <code>push.sh</code> sends it to itch.io.",
        "<code>LICENSES.txt</code>, with the notices of Godot's bundled libraries, shipped beside the game.",
        "The dry run itself, tagged <code>demo-0.0.1</code> on November 21."],
   left=[("Installing the build through the itch app with a claimed key.", "milestone 30"),
         ("An icon for the Windows executable, which still shows Godot's.", "unscheduled")],
   decided=["A Mac build and code signing are out of scope for the demo."])

ms(key="21", num="21", title="Saving, the Run Log and the Pause Menu in a run",
   short="Saving, the Run Log and the Pause Menu", phase="demo", status="done", adrs="0074",
   where="run/saved_run.gd, run/run_log.gd, tools/run_log/",
   summary="A run survives quitting. It is saved at each Node, continued from the main menu, and paused from the "
           "Stage Map, and what happened in it is written down.",
   did=["The saved run: a snapshot in <code>user://saves/run.json</code>, with the place of every random stream.",
        "It is saved each time one of a run's screens opens, never during an encounter.",
        "Continue on the main menu; quitting mid-encounter restarts that encounter.",
        "The Run Log: every choice the Hero made, a line each, in <code>user://run_logs/</code>.",
        "<code>replay.gd</code> replays a Run Log and names the first line that does not hold.",
        "Run Logs sent to a private Discord channel when a run ends, only once the player has agreed.",
        "The Pause Menu on the Stage Map and at Nodes, with Abandon Run and the Run Seed.",
        "New Run asks before a saved run is lost."],
   since=[("The Pause Menu on every other screen", "in milestone 28"),
          ("Old saves reading cards that became Card Specs", "in the demo's updates")])

ms(key="22", num="22", title="Choose your Hero and the Starting Pool", phase="demo", status="done", adrs="0037, amended",
   where="ui/choose_hero/, content/heroes/",
   summary="Who the Hero is. Choose your Hero opens with six Named Heroes, and New Run stands on the main menu in "
           "every build.",
   did=["Six Named Heroes: Elspeth, Jace, Liliana, Koth and Nissa, one to a color, and Urza with none.",
        "Choose your Hero: the Portrait at nine times its size, breathing and blinking, in an ornate steel rim.",
        "The Hero's name and Portrait carried into the run, its encounters and the Satchel.",
        "New Run on the main menu, and Begin Run, which is when a saved run is lost.",
        "A first Collection of 90 cards dealt from a Starting Pool, since replaced by two Packs (ADR 0124)."],
   left=[("The Custom Hero, Statuses and Barred Armor Slots.", "milestone 33"),
         ("More Named Heroes, and Starting Items.", "milestone 34")])

ms(key="23", num="23", title="What an Armor is", phase="demo", status="done", adrs="0106",
   where="run/armor.gd, run/starting_conditions/, content/armor/",
   summary="Armor the Hero wears, a Helm, a Cuirass and Greaves, each changing how every encounter starts. Taken "
           "ahead of milestone 22, so that <code>/add-armor</code> could make some.",
   did=["An Armor holds a name, its Armor Slot, its Starting Conditions, its Armor Icon and a price.",
        "Four Starting Conditions: more or less starting life, a smaller opening hand, extra free mulligans, an Emblem.",
        "The Armor held and what is Worn in each Armor Slot, logged, replayed and saved.",
        "Worn Armor's Starting Conditions brought into each encounter, within bounds.",
        "An Armor's words written from its Starting Conditions.",
        "The <code>--armor=</code> flag, to wear Armor in a debug encounter."],
   left=[("Barred Armor Slots.", "milestone 33")],
   since=[("Putting Armor on and taking it off in the Satchel", "in milestone 24"),
          ("Armor in Stores and Spoils, and in Troves", "in milestones 24 and 26"),
          ("Fifteen Armor authored, five sets of three, where seven were agreed", "with /add-armor")])

ms(key="24", num="24", title="The Store and the Satchel", phase="demo", status="done", adrs="0070, 0071",
   where="ui/store/, ui/satchel/, run/prices.gd, content/store_pools/",
   summary="Gold gets spent. Cards, Potions and Armor are bought and sold, Potions are held between encounters, and "
           "a win may pay an Item.",
   did=["The Satchel: Armor, Mods and Potions on three pages, with Armor put on and taken off there.",
        "Potions held between encounters, in place of the mock; nine are authored.",
        "The Store: nine goods rolled on arrival, each a card 75%, a Potion 20% or an Armor 5% of the time.",
        "One table of Rarity odds for each Tier, and one formula for every price (ADR 0070).",
        "The Collection Window, for selling cards from the Collection.",
        "Selling Items from the Satchel at either shop, built with milestone 25's Workshop.",
        "Items in Spoils, 15% of the time from a Lesser Villain, 35% from an Elite and always from a Boss.",
        "Since: Mods are applied from their entries in the Satchel, wherever it is open."],
   left=[("Barred Armor Slots in the Satchel.", "milestone 33"),
         ("More goods in a Store than nine.", "demo updates"),
         ("The Items only one Villain gives.", "demo updates"),
         ("A Store Pool of its own for each of Tiers 2 to 5; today all five hold the same 368 cards.", "unscheduled")])

ms(key="25", num="25", title="The Workshop and real Mods", phase="demo", status="built", adrs="0029, 0070, 0071",
   where="ui/workshop/, run/workshop_stock.gd, content/mods/",
   summary="Mods become real: bought, sold, taken off for a price, and put on the cards a Store sells. The work is "
           "in the tree and has shipped in every build since 0.1.0, but the roadmap does not mark it complete.",
   did=["The Workshop: four Mods rolled on arrival at the Tier's Rarity odds, each on a tag with its Mod Icon.",
        "Removal: a Mod or Hex off a card for 60 gold. A Mod goes back to the Satchel and a Hex is gone.",
        "Duplication, once each visit: an exact copy of a card, its Mods and Hexes included.",
        "The Collection Window for both, and selling from the Satchel at either shop.",
        "Mods and Hexes on the cards a Store sells.",
        "77 Mods (13 Common, 23 Uncommon, 24 Rare, 16 Mythic, 1 Unique) and 13 Hexes, where 12 and 6 were agreed."],
   left=[("Mark the milestone complete. The roadmap still calls the rest of the six Hexes to come, but there are thirteen.",
          "to confirm")])

ms(key="26", num="26", title="Elites and the Trove", phase="demo", status="done", adrs="0026",
   where="ui/trove/, run/trove_offer.gd, run/item_roll.gd",
   summary="A reward for taking on an Elite: a Trove of three Items after every Elite Encounter, won or lost, and the "
           "Hero takes one.",
   did=["Three Items rolled on arrival, a Potion 40%, a Mod 45% or an Armor 15% of the time, never the same one twice.",
        "The window opens over the dimmed Stage Map, with what is Worn down its left.",
        "It closes only once an Item is taken; the Satchel and the Deckbox still open from the Run Bar.",
        "The offer is kept in the saved run, so Continue comes back to the same three.",
        "A <code>--trove</code> debug flag.",
        "Since 0.2.0, one click on Take takes the Item; the Confirm after it is gone."],
   left=[("Barred Armor Slots in the Trove's window.", "milestone 33")])

ms(key="27", num="27", title="The Chaos Node and its Dilemmas", phase="demo", status="built", adrs="0110, 0129, 0024, 0029, 0070",
   where="ui/chaos/, run/dilemma.gd, content/dilemmas/",
   summary="The map's wild card: a Dilemma with a picture, a story and Choices that bring gains, losses or a fight. "
           "Ported on December 2 and shipped in 0.1.0, but the roadmap does not mark it complete.",
   did=["A Dilemma drawn on arrival and fixed whole, so Continue never rolls it again (ADR 0110).",
        "Choices whose Consequences bring gold, Hearts, cards, Items, Mods, Hexes, a Starting Condition for the next "
        "encounter or a fight, some left to chance.",
        "The Deckbox shut and the Hero held until a Choice is made; a Choice that cannot be taken is dimmed.",
        "Ten Dilemmas, six with a Consequence left to chance and two of them Rare.",
        "The Doppelganger, the one Unique Villain, who plays a copy of the Hero's Active Deck.",
        "Mirroring, the one Unique Mod, won from The Doppelganger.",
        "The Odds Bar on every Choice since, showing what it may bring and its odds (ADR 0129)."],
   left=[("Mark the milestone complete.", "to confirm")],
   decided=["What a Chaos Node holds is a Dilemma, never a Twist, and has no kinds.",
            "The odds were not to be shown. ADR 0129 reversed that for 0.2.0."])

ms(key="28", num="28", title="Playtest feedback", phase="demo", status="done", adrs="0074, amended",
   where="ui/run_pause.gd, ui/pause_reports.gd, ui/report_post.gd",
   summary="A playtester can say what went wrong from anywhere in the game. The Pause Menu opens on every screen but "
           "the main menu, with two reports to send from it.",
   did=["Escape opens the Pause Menu on every screen but the main menu.",
        "Report a Bug and Report Dumb AI: a Title, and what happened.",
        "Each is posted to a Discord Forum channel of its own, where it opens a thread.",
        "Sent with it: the version, the Run Seed, the system, the window's size, the Run Log and a picture, and "
        "with Report Dumb AI the Villain's AI Log.",
        "Reports are anonymous and mention no one; Open thread leads to the one just made."])

ms(key="29", num="29", title="Kitty Keep alone", phase="demo", status="done", adrs="0116",
   where="content/stages/kitty_keep.tres, run/content_stages.gd",
   summary="The demo plays one finished Stage, Kitty Keep, and goes on past its Boss by playing it again.",
   did=["A Stage is Ready or not, and a run draws only Ready Stages. The 24 placeholders never are.",
        "Kitty Keep: three Lesser Villains, three Elites and three Bosses, nine in all.",
        "“Coming Soon” after a Boss, with Next Stage and End Run, while the next Tier has no Ready Stage left.",
        "The Tier still raises the Spoils' gold and the shops' Rarity odds when a Stage is played again.",
        "Run Won after End Run shows only the Stages played, and its button leads to the main menu.",
        "Credits on the main menu, in every build."],
   left=[("More Ready Stages: a blue, a black, a red and a green one at Tier 1.", "demo updates")])

ms(key="30", num="30", title="The first build", phase="demo", status="built",
   where="tools/export/, docs/devlog/",
   summary="The demo in playtesters' hands: milestones 20 to 29 exported, tagged and pushed to itch.io. The build "
           "was tagged <code>demo-0.1.0</code> on December 3, but the roadmap does not mark the milestone complete.",
   did=["<code>demo-0.1.0</code>, then 0.1.1 and 0.1.2 the same day.",
        "<code>demo-0.2.0</code> on December 9, with Choose your Packs, the Odds Bar and fixes to encounters.",
        "The Chaos Node made the deadline, so the first build shipped with it switched on.",
        "Since 0.1.2, a running devlog list in <code>docs/devlog/next.md</code>, saved for each version as it is pushed."],
   left=[("Mark the milestone complete. The repo cannot show the check it asked for, the build installed through the itch "
          "app with a claimed key, nor the keys given out.", "to confirm")])

# ---------------------------------------------------------------- the demo's updates
ms(key="u-hints", num="Demo", title="Hints", phase="updates", status="planned",
   summary="One Hint for each of the game's screens, shown once, for a player who knows Magic but not ModMox.",
   left=[("A Hint each for Choose your Hero, Choose your Packs, the Deckbox, the deckbuilder and the Stage Map.", "planned"),
         ("A Hint each for an encounter, the Store, the Workshop, the Satchel, the Trove and a Chaos Node.", "planned"),
         ("Hints remembered as seen in the Profile.", "planned"),
         ("Every Hint's words agreed with the user first. Those for Choose your Packs already are.", "planned")],
   decided=["Hints teach the game's screens and how to walk a Stage, never Magic's rules."])

ms(key="u-spoils", num="Demo", title="Spoils of a Villain's own", phase="updates", status="planned",
   summary="Items that only one Villain pays when it is beaten.",
   left=[("<code>Villain.spoils</code> paid by the Villains of a Stage. None of them has any yet.", "planned"),
         ("Where a second Item goes on the Spoils screen, agreed with the user.", "planned")],
   since=[("A Unique Villain's own Item: The Doppelganger pays Mirroring", "in milestone 27")],
   decided=["Moved here from milestone 24."])

ms(key="u-content", num="Demo", title="Content, first round", phase="updates", status="progress",
   where="content/stages/, content/villains/, ui/encounter/",
   summary="The rest of Tier 1: a blue, a black, a red and a green Stage beside Kitty Keep, so that the game's "
           "balance can be judged before any tougher Stage is built.",
   did=["A player's Pain Portrait shows when they are hurt, and their Blink Portrait now and then.",
        "A Villain may play a setup for each Tier and hold Emblems of its own (ADR 0112)."],
   left=[("The four Stages. None is started: Kitty Keep is still the only Ready Stage.", "this milestone"),
         ("Sixteen Villains, at least two Lesser, one Elite and one Boss to a Stage, with their decks.", "this milestone"),
         ("A Portrait and a Pain Portrait for each of them.", "this milestone"),
         ("A Map Backdrop and Scenery for each Stage, last of all.", "this milestone")])

ms(key="u-look", num="Demo", title="Looking along the Stage", phase="updates", status="built", adrs="0121, 0034",
   where="ui/stage_map/",
   summary="The whole Stage can be looked over from the Stage Map, ahead and back. Shipped in 0.2.0.",
   did=["Look ahead and Look back, on Up and Down and the mouse wheel, a row at a time.",
        "The Stage Rail down the left: the whole Stage, the rows walked, the Hero and the rows in view.",
        "A click on a row of the rail goes there, and a return button brings the view back to the Hero.",
        "Both keys are Key Bindings, on the Controls Page.",
        "It replaces the Map View milestone 17 had left for later."])

ms(key="u-ai", num="Demo", title="Calibrating the AI", phase="updates", status="progress",
   adrs="engine 0123, 0020's addenda", where="tools/ai/, addons/modmox_ai/",
   summary="A way to measure whether a change makes the Villain play better, two misplays from the playtest fixed, "
           "and the AI's weights ready to be tuned by play. The first Calibration has not been run.",
   did=["Tournaments decided by a sequential test on Seed Pairs, played by five workers under <code>tools/guarded.sh</code>.",
        "Easy became Normal's judgment without Rollouts, so the Villain no longer pumps creatures for nothing.",
        "Passing and playing scored at the same moment, so Whitemane Lion no longer returns itself again and again.",
        "Each fix showed no loss in a Mirror Tournament at Easy.",
        "The Board Evaluator's weights and the combat settings moved into the AI Profile, each with its range.",
        "<code>calibration.sh</code>, which runs for many hours, can be stopped and taken up again, and ends with a report.",
        "Since 0.2.0: gang blocks of any size, and blocks and attacks that expect the other player's abilities."],
   left=[("The first Calibration, at Easy, its AI Profile offered to the user to adopt or not.", "this milestone"),
         ("The Tournament that measures expecting the other player's abilities, stopped after 27 seeds.",
          "this milestone")])

ms(key="u-packs", num="Demo", title="Choose your Packs", phase="updates", status="built", adrs="0124, 0037",
   where="ui/choose_packs/, run/pack.gd, content/packs/",
   summary="A new run's first Deck is two Packs of 20 cards, chosen as in Wizards' Jumpstart, in place of a "
           "Collection of 90 dealt from the Starting Pool. Shipped in 0.2.0.",
   did=["Three Packs of the Hero Color, then three more of any colors, all different, from the Run Seed.",
        "The two Packs are the first Deck, named after both, and the deckbuilder opens on it.",
        "Every Hero begins with 200 gold, and a card's Store price tops out at 100.",
        "Fifteen one-color Packs, three to a color, shipped in 0.2.0; there are eighteen now.",
        "A Pack drawn as a sealed wrapper with its Face Card's art, and a Packs page in the card gallery.",
        "The <code>/add-pack</code> skill, and a <code>--choose-packs</code> debug flag.",
        "The Starting Pool, its deal and its tests retired."],
   left=[("Its Hint, with the rest of the Hints.", "demo updates"),
         ("Ten two-color Packs, so that the first offer for a Hero Color is not always the same few.", "card track"),
         ("Locked Packs, which Achievements unlock.", "milestone 36")])

ms(key="u-store", num="Demo", title="More choice in the Store", phase="updates", status="planned",
   summary="A Store with more than nine goods, so that a Deck that starts as two Packs grows by the Hero's choices.",
   left=[("A design round of its own.", "planned"),
         ("More goods in a Store than its nine.", "planned")],
   note="Not started. The roadmap meant it to ship with Choose your Packs, but 0.2.0 went out "
        "without it, and a Store still rolls nine goods.")

ms(key="u-select", num="Demo", title="Selecting several cards in the deckbuilder", phase="updates", status="built",
   where="ui/deckbuilder/",
   summary="Left-clicks gather cards in the deckbuilder, and dragging any one of them moves them all. Shipped in 0.2.0.",
   did=["A left-click selects a card and a second lets it go, in the Collection and the Deck alike.",
        "Dragging a selected card carries them all, to a column or out of the Deck.",
        "Escape while cards are held puts each back where it was, still selected.",
        "The Pinned card, held in the Inspector by a right-click, is separate from the Selected cards.",
        "Cards the filter hides stay selected and move with the rest."],
   decided=["Left out: a Shift-click range, dragging a box, and a key to select all."])

ms(key="u-specs", num="Demo", title="Card Specs", phase="updates", status="built", adrs="engine 0130",
   where="addons/modmox_rules/src/cards/, tools/cards/",
   summary="Every card is a plain text file that a person can write and read. Committed on December 14, after 0.2.0, so "
           "no build has shipped with it yet.",
   did=["The <code>.card</code> file replaced the <code>.tres</code> for cards, Potions, Emblems and Token Definitions.",
        "Content now holds 783 cards, 9 Potions, 20 Emblems and 66 Token Definitions, every one a Card Spec.",
        "The engine reads and writes them, and a broken one names each mistake with its line.",
        "<code>card_tool.gd check</code> prints a card's rules text, or what is wrong with it.",
        "A run saved in 0.2.0 still loads, its old paths read as the new files.",
        "The Card Spec guide for contributors, rebuilt whenever a primitive changes."],
   decided=["Mods, Villains, Armor, decks and Packs stay <code>.tres</code> files."])

ms(key="u-patch", num="Demo", title="Updates without a new download", phase="updates", status="progress", adrs="0132",
   where="run/patch_loader.gd, docs/updater_proposal.md",
   summary="A playtester downloads the whole game only for a Release. Each Patch of it, a pack of the files changed "
           "since, loads over it as the game starts.",
   did=["Agreed: x.y.0 is a Release, a full download, and x.y.z is a Patch of it.",
        "<code>PatchLoader</code>, the first thing the game loads, puts the installed Patch over its own Release.",
        "A Patch that breaks two starts in a row is skipped, and one from another Release is left alone."],
   left=[("Fetching a Patch: a signed Update Manifest, the download, and the Restart dialog. Proposed, not agreed.", "this milestone"),
         ("Where Patches are hosted, and <code>push.sh</code> building and uploading them.", "this milestone"),
         ("Whether a Patch may change the saved run's format.", "open question"),
         ("Release 0.3.0, the first build to carry the loader.", "this milestone")])

# ---------------------------------------------------------------- after the first build
ms(key="31", num="31", title="The Encounter Reveal", phase="after", status="planned",
   summary="The screen between arriving at an encounter and the Deckbox: who the Hero is about to face.",
   left=[("A short animation that reveals the Villain and rests on the Hero against the Villain.", "planned"),
         ("From there, the Satchel, or Start, which opens the Deckbox as now.", "planned"),
         ("A design round and a prototype of its own.", "planned"),
         ("ADR 0037 amended, since the Deckbox would no longer open by itself.", "planned")])

ms(key="32", num="32", title="The Vault", phase="after", status="planned",
   summary="The gold still held when a run is won is kept from one run to the next.",
   left=[("Gold into the Vault after a won run, kept in the Profile.", "planned"),
         ("Trial won says so, and the main menu shows the Vault's total.", "planned")],
   decided=["Carried in from 19: the gold left at the end of a won run.",
            "Nothing spends it until milestone 35's Bazaar."])

ms(key="33", num="33", title="The Custom Hero and Statuses", phase="after", status="planned",
   summary="What milestone 22 left out of Choose your Hero.",
   left=[("The Custom Hero: a name, a Hero Color or none, and a Portrait from a set of more than ten.", "planned"),
         ("Statuses for every Hero, a Named Hero's its own and the Custom Hero's picked in a pop-up.", "planned"),
         ("Their percentages applied to the Vault.", "planned"),
         ("A Barred Armor Slot's red X, on Choose your Hero and in the Satchel.", "planned")],
   since=[("Portraits drawn for it: Garruk, Tibalt, Chandra and Gideon", "with /draw-portrait"),
          ("The Starting Conditions a Status will share with Armor", "in milestone 23")],
   decided=["Carried in from 13g: choosing a Portrait.",
            "A Boon can be picked only once an Achievement has unlocked it (milestone 36)."])

ms(key="34", num="34", title="Content, the rest", phase="after", status="planned",
   summary="The full game's content.",
   left=[("The other twenty Stages, Tiers 2 to 5, in place of the placeholders.", "planned"),
         ("More Named Heroes, each with its Statuses and Starting Items.", "planned"),
         ("More Packs.", "planned")])

# ---------------------------------------------------------------- between
ms(key="35", num="35", title="The Profile and the Bazaar", phase="between", status="planned",
   summary="What lasts between runs, and the main menu finished.",
   left=[("The Profile: what lasts between runs.", "planned"),
         ("The Bazaar's unlocks, bought with the Vault's gold.", "planned"),
         ("Settings on the main menu, and developer entries behind a debug flag.", "planned")],
   since=[("Credits on the main menu", "in milestone 29"),
          ("Developer entries left out of the exported game", "in milestone 20")])

ms(key="36", num="36", title="Achievements", phase="between", status="planned",
   summary="Goals across runs, and what they unlock.",
   left=[("Achievements, with their corner notice.", "planned"),
         ("Packs unlocked (ADR 0124).", "planned"),
         ("Boons unlocked.", "planned")])

ms(key="37", num="37", title="The Tutorial", phase="between", status="planned",
   summary="Teaching the game to a new player.",
   left=[("The Tutorial.", "planned")])

ms(key="38", num="38", title="The Gallery", phase="between", status="planned",
   summary="Everything the player has seen and done, in one place.",
   left=[("Achievements.", "planned"),
         ("The Card Encyclopedia.", "planned"),
         ("The Stage Encyclopedia.", "planned"),
         ("The Hall of Fame.", "planned"),
         ("The developer tool Card Gallery renamed Card Viewer.", "planned")],
   decided=["Carried in from 15 and 19: the Hall of Fame."])

# ---------------------------------------------------------------- the card track
ms(key="track", num="Cards", title="The card track", phase="track", status="ongoing", adrs="0040, engine 0001",
   where="content/cards/, docs/waiting_cards.md",
   summary="Cards are added between milestones, at any time, outside the ladder. A mechanic enters the engine with "
           "the first card that needs it, and the user agrees each new primitive before it is built.",
   did=["783 cards in Content, up from 758 in <code>demo-0.2.0</code>, each held to its Oracle Data.",
        "Attached permanents: Equipment and Auras; and counters, +1/+1, -1/-1 and stun.",
        "Tokens, Treasures among them, copies of permanents and spells, and changing control.",
        "Spells: modes, flashback, overload, escape, Adventures, X, and damage divided among targets.",
        "Libraries: searching, surveil, milling, and looking at or casting from the top card.",
        "Lands and mana: cycling and landcycling, mana of any color, and mana abilities that cost mana.",
        "The legend rule, extra turns, and all nine Power-9 cards.",
        "Since 0.2.0: escape, 25 more cards, and Card Specs to write them in."],
   left=[("Restricted mana, “Spend this mana only to …”, which Steelswarm Operator waits on.", "on demand"),
         ("“Returned this way”, half built, for Nurturing Pixie and a Pack still being made.", "this milestone")],
   note="The card track has no number and no end, so it is not counted among the milestones.")
