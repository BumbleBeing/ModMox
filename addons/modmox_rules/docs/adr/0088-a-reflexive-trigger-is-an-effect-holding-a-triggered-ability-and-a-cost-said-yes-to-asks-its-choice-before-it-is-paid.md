# A reflexive trigger is an effect holding a triggered ability, and a cost said yes to asks its choice before it is paid

Kishla Trawlers brought the first reflexive triggered ability: "When this creature enters, you may exile a creature card from your graveyard. When you do, return target instant or sorcery card from your graveyard to your hand." CR 603.12: a resolving spell or ability may create a triggered ability that triggers "when [a player] does" the action it offers. It triggers then, and is put on the stack the next time a player would receive priority, with its targets chosen as any triggered ability's are. So the target is chosen after the creature card is exiled, the opponent may respond to it, and a card returned is one still there.

**"When you do, [ability]" is a `ReflexiveTriggerEffect`, an effect holding a `TriggeredAbility` with no trigger.** As it happens it performs an `AbilityTriggeredEvent` with a `PendingTrigger` for that ability, and from there it is like any other: the trigger procedure orders it with the other pending triggers, asks its mode and targets as it goes on the stack, and removes it when none can be chosen (CR 603.3c-d). A `PendingTrigger` already holds the ability itself and the stack object keeps it, so nothing needs an index into the source's abilities to find it. Its source is the source of the ability it is part of, as it last existed if it has gone (`object_or_last_known()`, CR 608.2h), so a Trawlers bounced in response still returns the spell; its controller is that ability's controller, and its place among the source's abilities that ability's place. Its targets are its own, so `selections()` returns none: the ability holding it targets nothing for them and can't be kept from resolving by them. A triggered ability with no trigger is never among a card's abilities, so trigger detection never sees one. Rejected: a delayed trigger with an event of its own ("whenever you exile a card"), since nothing else waits for it and CR 603.12 ties it to the action of this one ability; and resolving the return as part of the first ability, which is not targeting and lets no one respond.

**"You may exile a creature card from your graveyard" is a `MayPayEffect` whose cost is an `ExileFromGraveyardCost`**, as Guiding Hydra's "you may remove a +1/+1 counter" is a `RemoveCountersCost` (ADR 0076). Its `filter` says which cards of the payer's graveyard may go, authored without "from your graveyard", which the cost says. The question is asked only while such a card is there, so a yes always exiles one, and "When you do" follows a real exile; it needs nothing of its source, so it is paid after the Trawlers has left too. Rejected: a `MayEffect` around an `ExileEffect` of a chosen card, whose yes is a yes even when there is nothing to exile, which would make the reflexive ability trigger for nothing.

**A cost said yes to that asks a choice asks it before it is paid.** `ResolutionProcedure` asks the cost's `choice()` once yes is answered, and pays it with the card chosen; until then the effect has no answer. `ExileFromGraveyardCost.choice()` is a `ChooseObjectDecision` whose new `purpose` is `EXILE_FROM_GRAVEYARD`, among the cards of the payer's graveyard, with no choice index, and the procedure names the ability resolving as its stack object. A new decision kind was not needed: a `ChooseObjectDecision` among cards in a graveyard was already shown and answered for Speak Secrets (ADR 0080). What "If you do" reads (`YouDidCondition`) is set once the card is paid.

The GUI clicks the card in the Graveyard window as it does any `ChooseObjectDecision`. The Info Panel says, in the user's words, "Exile a creature card from your graveyard for Kishla Trawlers", as Fear of Isolation's cost does, and it can't be canceled, since the ability is resolving. The yes or no reads "Kishla Trawlers's ability: exile a creature card from your graveyard?", made from the cost's words as Guiding Hydra's is. On the stack the reflexive ability reads as what it does, "Return target instant or sorcery card from your graveyard to your hand." `AbilityText` prints the whole ability as Oracle does, "you may exile a creature card from your graveyard. When you do, return ...", and a reflexive ability alone as "When you do, ...". The Agent says yes as it does to any "you may" that harms nothing of its own, then exiles the creature card with the least mana value, in both modes, since no simulation sees a graveyard; the spell it returns is chosen as any target is.

Left out until a card needs them (ADR 0001): a reflexive ability after anything but a "you may" with a cost, "When you don't", exiling more than one card, and a cost said yes to whose choice is not a card of a graveyard.

## Addendum: sacrificing a permanent as the cost said yes to

Selfcraft Mechan says "When this creature enters, you may sacrifice an artifact. When you do, put a +1/+1 counter on target creature and draw a card." **`SacrificePermanentsCost` is "Sacrifice [count] [filter]"** (CR 701.21a): the payer chooses which of the permanents they control that match, and those move to their owners' graveyards together, as new objects (ADR 0008), with `ZoneChangeEvent.Reason.SACRIFICE`. A player can sacrifice only a permanent they control, so the filter is authored without "you control", which "sacrifice" says, and the source itself may be chosen when it matches: a Mechan may sacrifice itself, and its reflexive ability then works from it as it last existed (CR 608.2h). It is not destruction, so indestructible and regeneration never stop it. `SacrificeThisCost` stays as it is: it needs no choice.

**Its choice is a `ChoosePermanentsDecision` whose purpose is `SACRIFICE`**, as returning and tapping ask theirs, so it works the same as an additional cost or an activated ability's cost. As the cost a "you may" said yes to, `ResolutionProcedure` asks it before paying, as it asks which card to exile: the cost's choice it holds may now be either kind of decision, and the next answer while it is held pays the cost. The turn procedure sends a `ChoosePermanentsDecision` to the resolution while one is under way and no cast is. The Info Prompt says "Sacrifice an artifact for Selfcraft Mechan", the user's words, with no Cancel while a triggered ability pays it as it resolves.

**What a reflexive ability does is one clause after "When you do"**: "put a +1/+1 counter on target creature and draw a card". Worded as two sentences, the second would read as though it happened whether or not you did.

The AI says yes or no as it does to any "you may" with a cost (FULL simulates both), sacrifices its least valuable artifact, and aims the counter at a creature of its own.

**A one-shot token is worth `AiBoardEvaluator.ONE_SHOT_TOKEN_VALUE`, 15** (since ADR 0123, the AI Profile's `used_up_token_value`, which a Calibration tunes, as it does the other worths here). The Board Evaluator values a noncreature permanent at 50 and 30 more for each point of its mana value, a calibration for a card someone spent to put it there. A Treasure, a Clue or a Map was the same 50, more than a land (8) or a card of mana value 4 in hand (45), so a FULL Agent kept a Treasure rather than trade it for a +1/+1 counter and a card, and would not cash in a Map to explore. A noncreature token whose every ability sacrifices it gives one payoff and is gone, and no card was spent on it, so it is now worth what a card of mana value 1 is in hand (`hand_card_value` and `hand_mana_value_bonus` together), and Selfcraft Mechan's Agent says yes with a Treasure out. A card that is used up too, as Ominous Parcel is, keeps its card's worth, as does a token with a lasting ability. Only the Treasure Jewel Thief makes, in the Frondland Felidar Villain's deck, met it in play then. A spell that draws two cards paid for with a Treasure still scores about even, since cards in hand are worth what they cost: that is the evaluator's view of card draw, not of the Treasure.

Left out until a card needs them (ADR 0001): sacrificing more than one of several kinds ("sacrifice two creatures and an artifact"), and a resolving spell's or activated ability's "you may sacrifice", whose Info Prompt would need a Cancel rule of its own.

## Addendum: sacrificing as an effect

Agent of the Fates says "Heroic — Whenever you cast a spell that targets this creature, each opponent sacrifices a creature of their choice." Sacrificing is the same act whether it pays a cost or is an effect (CR 701.21a): its controller moves the permanent to its owner's graveyard, and indestructible and regeneration never stop it.

**"[players] sacrifice(s) [count] [filter]" is `SacrificeEffect`**, an effect beside `SacrificePermanentsCost`, with a Selection of who sacrifices, a count and a Filter authored without "you control". As it begins its player is asked the same `ChoosePermanentsDecision` with purpose `SACRIFICE`, marked `is_for_effect`, but only when there is a choice, as `DiscardEffect` asks (CR 701.9a): with that many matches or fewer they are all sacrificed, and with none nothing happens. The answer comes back to the effect as any decision an effect asks as it begins does (`ResolutionProcedure` takes it as the begin answer), never through the cost being paid. The permanents move together with the reason `SACRIFICE`, so a sacrificed creature dies.

**Only one player sacrifices for now.** Each opponent is one player in a game of two; several players, each choosing in turn order (CR 101.4), wait for a card that says "each player", as several discarding players do. Amended: the Mod Cataclysmic's "each player chooses a creature they control, then sacrifices the rest" was the first, and has an effect of its own (the addendum "each player keeping one and sacrificing the rest"); `SacrificeEffect` still has one player.

**The prompt says what the effect makes the player do** (the user's words): "Agent of the Fates: sacrifice a creature", the source's name for an ability and the spell's for a spell, as a search's prompt is worded, and it can never be canceled, since nothing is being cast. A cost's prompt stays "Sacrifice an artifact for Selfcraft Mechan".

The Agent picks what to sacrifice as it picks a cost's (`_choose_permanents()`): FULL simulates each pick, CHEAP gives up its least valuable permanent. `AbilityText` says "each opponent sacrifices a creature", and "sacrifice a creature" for you; "of their choice" says nothing more, since a player always chooses what they sacrifice.


## Addendum: exiling several cards from the graveyard

Kessig Wolfrider says "{2}{R}, {T}, Exile three cards from your graveyard: Create a 3/2 red Wolf creature token." `ExileFromGraveyardCost` took one card; it now has a **`count`** (1 by default, so every card saved before reads as it did), and a null Filter is any card.

**It can be paid only while its payer's graveyard holds `count` matching cards**, so the ability is not offered with fewer.

**Its choice is asked once for each card.** `CastProcedure` asks the same `ChooseObjectDecision` with purpose `EXILE_FROM_GRAVEYARD` again until `count` cards are exiled, each card exiled as it is chosen (CR 601.2h: the costs are paid in any order, and these cards wait on nothing). Each pick is among the cards still there. Asking once for all the cards was turned down: it needed a new kind of decision and a new way to pick several cards in the Graveyard window, where one click a card is what the window already does. The decision carries `exile_count` and `exiled_before`, so the prompt can count down in the user's words: "Exile three cards from your graveyard for Kessig Wolfrider", then "Exile two more cards …", then "Exile one more card …". A cancel takes back every card exiled so far, as it takes back the cast.

**The Agent picks each card as it picks one** (least mana value). `AbilityText` says "Exile three cards from your graveyard".

Left out until a card needs it: several cards exiled for a cost said yes to as an effect resolves, as Kishla Trawlers's "you may exile a creature card" is.

## Addendum: discarding a card as the cost said yes to

Irreverent Gremlin's "you may discard a card. If you do, draw a card." could not be a `MayEffect` around a `DiscardEffect`: a "you may" cannot wrap an effect that asks a choice of its own, and with an empty hand its yes would draw a card for discarding none, where "if you do" means it was done (CR 118.3, 608.2c).

**`DiscardCardsCost` is "Discard [count] cards" as a cost** (CR 701.9a): payable only while the payer's hand holds that many, so a "you may" with it is not asked with an empty hand. Its choice is the `ChooseCardsToDiscardDecision` a `DiscardEffect` and cleanup ask, asked only when there is a choice, so the GUI's discard picks and the Agent's choice of the card it can least use serve it unchanged; a hand of exactly that many is discarded whole. `ResolutionProcedure` holds it as the cost's choice as it holds the other kinds, and an answer to it while it is held pays the cost rather than beginning an effect. The cards discarded move together, as new objects in the graveyard (ADR 0008).

Left out until a card needs them (ADR 0001): a discard as the cost of a cast or an activation ("{T}, Discard a card: ..."), which `CastProcedure` would ask with its other choices, and discarding a card of a kind ("discard a creature card").

## Addendum: a reflexive trigger after "you may pay {X}"

Wildborn Preserver says "Whenever another non-Human creature you control enters, you may pay {X}. When you do, put X +1/+1 counters on this creature." A `MayPayXEffect` (ADR 0061) holds the `ReflexiveTriggerEffect`, and the reflexive ability's "X" is the X paid for the ability that held it.

**A reflexive trigger carries the X paid.** `ReflexiveTriggerEffect` puts the context's X on its `PendingTrigger` (`paid_x`), which puts it on the ability's object on the stack (`MmGameObject.paid_x`, copied with it), and the context the ability is worked out in starts with it, so `PaidXValue` reads it, as a delayed trigger's "it" is carried (engine ADR 0103). Paying 0 is paying, so the reflexive ability triggers and puts no counters; declining triggers nothing. The counters wait on the stack, so a Preserver removed in response gets none.

`AbilityText` words it "you may pay {X}. When you do, put X +1/+1 counters on this creature."

The Agent needs nothing of its own: what the "you may pay {X}" offers asks nothing as it begins, so only the most X is worth paying, which a CHEAP Agent pays and a FULL one weighs against declining.


## Addendum: discarding your hand as a cost

Reverberating Summons brought "{1}{R}, Discard your hand, Sacrifice this enchantment: Draw two cards.", the first cost that discards a whole hand.

**`DiscardHandCost` is "Discard your hand" as a cost** (CR 701.9a), with no fields. It asks nothing: every card of the payer's hand goes to their graveyard in one batch (ADR 0017). It is always payable, an empty hand too, since discarding a hand of no cards still discards your hand, as Lion's Eye Diamond's ruling says. A `DiscardCardsCost` counting the hand was turned down: its count is fixed as the card is written, and it cannot be paid with fewer cards. `CastProcedure` pays it as it pays every cost that asks nothing, once the mana is paid (CR 601.2h lets the costs be paid in any order), and it needs nothing of its source, so the Summons's own sacrifice beside it does not matter.

`AbilityText` says "Discard your hand". On the Encounter Screen nothing changes: the ability is clicked as any other, and nothing is asked of the hand.

The Agent needed nothing of its own: the simulation sees the hand gone. An ability that only draws has the Timing Tag `SPARE_MANA`, so it is weighed at the other player's end step, where its Agent test trades the Summons for two cards with an empty hand and keeps a hand of good cards.

Left out until a card needs them (ADR 0001): "discard your hand" as an effect, and "discard your hand, then draw that many cards".


## Addendum: each player keeping one and sacrificing the rest

The Mod Cataclysmic gives "When this creature enters, each player chooses a creature they control, then sacrifices the rest.", in the words of Single Combat. It is the first effect where each player chooses.

**"Each player chooses a [filter] they control, then sacrifices the rest" is `SacrificeTheRestEffect`**, with a Filter authored without "they control" and no Selection of players, since it is always each player. In turn order from the active player (CR 101.4), each player who controls more than one match chooses the one they keep, knowing what was chosen before them; then every other match is sacrificed, everyone's in one batch (ADR 0017), with the reason `SACRIFICE`, so each dies. A player with one match keeps it unasked, and one with none is passed over. "The rest" is the rest of the matches, as Single Combat's ruling says, never the player's other permanents.

**Each choice is a `ChoosePermanentsDecision` of one, with a new purpose, `KEEP`**, marked `is_for_effect`: the permanent picked stays. Asking for all but one to sacrifice was turned down: it is more clicks than the card's words, which name one. The first player with a choice is asked as the effect begins, and the second through `decision_once_answered()` (engine ADR 0057's third addendum), the two decisions an effect may ask; a third player waits for a game of more than two (ADR 0001). Its prompt, in the user's words, is "Cataclysmic Grizzly Bears: choose a creature to keep", the source's name as a sacrifice effect's prompt says it, and it can never be canceled.

`AbilityText` says "each player chooses a creature they control, then sacrifices the rest". The Agent picks what to keep as it picks what to sacrifice (`_choose_permanents()`): FULL simulates each pick, and CHEAP keeps its most valuable permanent.
