# Ward is a becomes-the-target trigger, and "unless its controller pays" asks a yes or no, then pays as a cast does

Ward came on the card track with Leonin Lightbringer, a card of the Villain deck `kemba_kha_enduring`: "Ward {2}" (CR 702.21a), "Whenever this permanent becomes the target of a spell or ability an opponent controls, counter it unless that player pays {2}." It was Set Aside until the Hero could pay a cost while something resolves. ADR 0061 built that payment loop, and the user judged that Ward then needed no GUI prototype.

**Ward is a triggered ability built from three general parts.** `WardAbility` extends `TriggeredAbility` and is authored with its `mana_cost` alone. As `CyclingAbility` does, it makes its own trigger and effect, and they are saved with it, so a Modification changes them the same way.
- **The trigger.** A `BecomesTargetTrigger` with `IsSourceFilter` ("this permanent") and `whose = OPPONENT`, compared with the controller of the spell or ability. It matches a `TargetChosenEvent`, so it triggers as each target is chosen (CR 601.2c, 603.3d) and goes on the stack once the spell or ability is (CR 603.3).
- **What the trigger points at.** "That player" is the controller of the spell or ability and "it" is the stack object. Ward refers to the spell; it does not target it, so it never fizzles and nothing can make it target something else.
- **The effect.** A `CounterEffect` with `TriggeringObjectSelection` and its new field `unless_paid`.

Rewinding a cast also takes back the trigger it made. A spell with several targets triggers ward once for each warded permanent it targets, and declining any one of them counters the whole spell.

**"Counter it unless its controller pays [cost]" asks a yes or no, then pays as a cast does** (CR 118.12).
- As the effect begins, the controller of the stack object it would counter is asked a `ChooseYesOrNoDecision`. That decision gained `cost`, which is null for a plain "you may". Its `effect` is now "what the question is about".
- Nothing is asked if that object has already left the stack, or if `ManaPayment.can_afford()` says the payer could not pay. In the second case the object is countered (CR 118.3).
- A yes starts a `ManaPaymentProgress` for the cost in `ResolutionProcedure`, as an X does. Once it is paid, the effect gets its yes and counters nothing. A no counters.
- Because `can_afford()` is exact, a payment that is begun always finishes. The procedure copies `_is_paying_for_yes` in `copy_for()`, so a Simulation Copy made mid-payment carries on alike. The yes and each payment are plain ints in the decision log (ADR 0010).
- A separate decision kind with a decline built into `PayManaDecision` was rejected: the yes or no and the payment loop already existed and already had inputs.

**The AI.**
- **Paying.** A CHEAP Agent pays a cost it is asked about. It is asked only when it can pay, and the spell was worth casting. A FULL Agent simulates paying and declining, with paying as the default the other must beat.
- **Choosing targets.** A CHEAP Agent skips an opponent's warded candidate when it could not pay both the spell's mana cost and the ward cost together. A FULL Agent simulates each target, ward trigger and payment included, so it needs nothing new.
- No Timing Tag changes: nobody casts ward.

**The words.** `AbilityText` prints "Ward {2}" as a keyword, with its cost alone, as equip does. On the stack it reads "Counter that spell or ability unless its controller pays {2}." The trigger reads "whenever [this creature] becomes the target of a spell or ability an opponent controls".

Left out until a card needs them (ADR 0001):
- a ward cost that is not mana ("Ward—Pay 3 life");
- "unless [a player] pays" for several spells at once, or by a player other than the controller of what is countered;
- one permanent made the target of one spell twice. Through two "target" words it becomes the target once, but triggers twice here.

## Addendum: the same question asks "you may pay {1}"

A `ChooseYesOrNoDecision` with a `cost` is also asked by a `MayPayEffect` with a mana cost, as Myrsmith's "you may pay {1}" (ADR 0076's addendum): yes is paid the same way, and then what the effect offers happens instead of nothing being countered. The Encounter Screen marks what ward would counter only for a ward trigger.

## Addendum: spells a permanent keeps from being countered

Destiny Spinner says "Creature and enchantment spells you control can't be countered." `CantBeCounteredAbility` is said only of the spell itself; this one is a permanent's, and reaches its controller's other spells.

**`SpellsCantBeCounteredAbility` is a static ability with a `filter`**, "[filter] spells you control can't be countered", working while its permanent is on the battlefield. "You control" is part of the words, so the filter leaves it out, and a spell an opponent controls is never reached.

**Whether a spell can be countered is asked of `CounterRules.can_be_countered()`**, which `CounterEffect` asks for each spell it would counter, and the Agent asks before it aims a counter or casts a cheap one: a spell can't be while it has `CantBeCounteredAbility`, or while a permanent its controller controls has a `SpellsCantBeCounteredAbility` whose filter it matches. An ability can always be countered. As before (CR 101.2), a counter may still target such a spell and resolves doing nothing to it, and ward's "unless that player pays" asks no one to pay for it.

`AbilityText` joins the kinds of spell with "and": "Creature and enchantment spells you control can't be countered."

Left out until a card needs them (ADR 0001): "can't be countered" for abilities, and for an opponent's spells.

## Addendum: a spell countered into exile

No More Lies says "Counter target spell unless its controller pays {3}. If that spell is countered this way, exile it instead of putting it into its owner's graveyard."

**`CounterEffect` has `is_exiled_instead`**: each spell it counters goes from the stack to exile rather than to its owner's graveyard (CR 614.1a), its move still a counter (`ZoneChangeEvent.Reason.COUNTER`). It is a field of the effect, not a replacement effect of its own, since it reaches only what this effect counters. A spell paid for is never countered, so nothing is exiled; one whose controller could not pay is countered into exile, unasked, as before. A copy goes there too and ceases to exist (CR 704.5e).

`AbilityText` prints Oracle's words after the counter. The Agent needed nothing: it aims and casts the counter as it does Divert Disaster's.

## Addendum: "for the first time each turn" (valiant)

Emberheart Challenger says "Valiant — Whenever this creature becomes the target of a spell or ability you control for the first time each turn, exile the top card of your library. Until end of turn, you may play that card." Valiant is an ability word, with no rules meaning (CR 207.2c). What it marks is a becomes-the-target trigger that waits for the creature's first time each turn, and that first time counts whether or not the ability triggered then: a creature its controller targeted while it had lost all abilities has had its first time, and can't trigger later that turn once it has valiant again. "This ability triggers only once each turn" (`TriggeredAbility.is_once_each_turn`, ADR 0054's addendum) counts the ability triggering instead, so it would trigger then; the user ruled it was not good enough.

**It is `BecomesTargetTrigger.is_first_time_each_turn`.** With it, the trigger matches only a `TargetChosenEvent` that was its target's first time this Game Turn as the target of a spell or ability of that event's player, the controller of the spell or ability, whom `whose` already compares with the ability's controller. So an opponent's spell aimed at a valiant creature neither triggers it nor spends its first time, and an activated or triggered ability its controller controls counts as a spell does.

**The targeted object keeps the record, by player and Game Turn, as ADR 0054's marks are kept.** `MmGameObject.targeted_game_turn` holds, for each player, the latest Game Turn they made it the target of a spell or ability they control; `TargetChosenEvent` sets it as it is applied, for a Game Object (never a player), and first notes on itself whether it was the first this turn (`is_first_this_turn`), as `AbilityTriggeredEvent` notes its Game Turn. The trigger reads the event, so it never depends on how the events are batched. Nothing clears the record as a turn begins, "each turn" includes the other player's, and an object that leaves and returns is a new object with a first time of its own (ADR 0008). It is copied with the object and in the fingerprint, so Simulation Copies, replays and undo keep it, and a cast canceled after its target was chosen (CR 728) is rewound with its record. Rejected: an intervening "if", which is asked again as the ability resolves, after this targeting has been counted; a list of the turn's targetings on the game state, as what died this turn is kept (ADR 0095), since this belongs to one object and must end with it; and reading the event log (conventions, hard rule 6). The record holds every targeting, a spell's on the stack or a graveyard card's too, since a valiant ability could be granted to anything.

Because the event says whether it was the first, a spell aimed at a valiant creature through two "target" words (CR 601.2c) triggers it once, though a plain becomes-the-target trigger still triggers twice (this ADR's "left out"). A new target chosen for a copy is chosen through the same event, so it counts, as the Bloomburrow release notes say; a target a copy keeps is not chosen again (CR 707.10c, as the engine already reads it for ward), so it does not.

`AbilityText` adds "for the first time each turn" after whose spell or ability: "Whenever this creature becomes the target of a spell or ability you control for the first time each turn, …". The ability word is left off, as heroic's, raid's and infusion's are, and it is no keyword, so it has no Keyword Chip, Reminder or Keyword Icon (the user's choice).

**The Object View lists the abilities whose first time has passed.** `MmObjectView.first_times_passed_this_turn` holds the place of each triggered ability of the object's current abilities that is a `BecomesTargetTrigger` of "this creature" with the flag, whose first time this turn has passed for its controller (`BecomesTargetTrigger.is_first_time_passed()`), whether or not it triggered then. It is public, like the permanent. The Encounter Screen shows it in State Information only, without dimming the card (game ADR 0055's addendum).

**The Agent needed nothing.** The record is on the Game Object, so every Simulation Copy carries it and a FULL Agent's lookahead never sees a second trigger; the simulation of each target plays valiant's trigger as it plays heroic's, and the card valiant exiles is one more cast among its priority actions (ADR 0100). Its Agent test casts the card its valiant creature exiled. The Agent does not aim spells at its own valiant creature for the card's sake: the Board Evaluator gives no worth to a card in exile its player may play, Clockwork Percussionist's and Experimental Synthesizer's alike, and a pump until end of turn is judged after the turn, when that card may no longer be played. The user chose to leave that for a change of its own.

Left out until a card needs them (ADR 0001): "for the first time each turn" with `whose` ANY, anyone's spell or ability, and "whenever you gain life for the first time each turn" (ADR 0082), which would keep its own record.
