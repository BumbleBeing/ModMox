# An ability that works from the graveyard says so, and the graveyard is listed last

Sanitarium Skeleton brought the first activated ability that works in a graveyard: "{2}{B}: Return this card from your graveyard to your hand." An ability whose cost or effect moves its own card out of a zone works only in that zone (CR 113.6k). ADR 0059 made the hand the first place other than the battlefield and the command zone where an ability works, and left the graveyard for later.

**`ActivatedAbility.is_activated_from_graveyard` says where it works, as `is_activated_from_hand` does for the hand.** `ActivatedAbility.works_in()` is still the one check: an ability with the field set works only while its card is in its owner's graveyard; one with `is_activated_from_hand` only in its owner's hand; and every other one anywhere but those two, so a creature's ability does nothing once the creature has died. The two fields are never both set. The field is saved with the ability, so a Modification could change it. Deriving it from the effect, a `ReturnToHandEffect` of `SourceSelection`, was turned down for the reason ADR 0059 turned it down for the hand: "works from the graveyard" is the rule, and the effect only follows from it. A zone field in place of the two booleans was turned down too, since `is_activated_from_hand` is saved in Content and its default may not change (conventions, "`@export` defaults are part of the save format").

**`ManaPayment.sorted_sources_of()` lists the graveyard after the hand.** It is still the one list of everything a player may activate from: permanents, then Emblems and Potions, then the cards in their hand, then the cards in their own graveyard, each in ID order. Only a card's owner may activate its abilities there, since a player's graveyard holds only cards they own (CR 404.1) and the list is of the player's own. The graveyard comes last so that every action offered before keeps its index, and a Decision Log replays as it did (ADR 0010, 0012).

**It has no timing restriction**, as cycling has none: its owner activates it whenever they have priority, in either player's turn. It uses the stack (CR 602.2a), and its source is found again as it resolves: once the card has left the graveyard it is a new object (ADR 0008), so a second activation still waiting returns nothing (`SourceSelection` selects nothing).

`AbilityText` prints it as Oracle does: an ability that works from the graveyard calls its source "this card", and a return of its own card says "from your graveyard", in the card's text, a row of the Option Menu and the stack alike: "{2}{B}: Return this card from your graveyard to your hand." It is no keyword, so it has no Keyword Chip, Reminder or Keyword Icon.

**On the Encounter Screen it is clicked in the Graveyard window**, as a card with flashback is (game ADR 0049): the Hero's graveyard pile glows purple, the color of an ability to activate, and a click on the card there activates it. The window stays open after the click, since the card is still in the graveyard and still offers its ability.

**The Agent returns its card with mana to spare.** An ability that works from the graveyard and only returns its own card to its owner's hand gets the Timing Tag `SPARE_MANA`, as cycling does (ADR 0059): it is considered in the other player's end step, when untapped mana would go unused, and in response to the other player's spell or ability, not in its owner's main phase, where the mana may yet cast something.

Cult Conscript's "Activate only if a non-Skeleton creature died under your control this turn" came next (ADR 0095). Left out until a card needs them (ADR 0001): abilities that work from exile or the library; costs that exile the card from the graveyard (unearth, scavenge, embalm); and triggered abilities that work from the graveyard.

## Addendum: a triggered ability that works from the graveyard

Phoenix Chick says "Whenever you attack with three or more creatures, you may pay {R}{R}. If you do, return this card from your graveyard to the battlefield tapped and attacking with a +1/+1 counter on it." It is the first triggered ability that works in a graveyard.

**`TriggeredAbility.is_triggered_from_graveyard` says where it works**, as `is_activated_from_graveyard` does for an activated ability, and for the same reasons: it is the rule, and it is saved with the ability. Such an ability works only while its card is in a graveyard, and never on the battlefield, so Phoenix Chick attacking with two others triggers nothing. Every other triggered ability still works only from the battlefield, the command zone or, for "When you cast this spell", the stack.

**`TriggerDetection.observers()` adds the cards in each player's graveyard that have such an ability**, after the battlefield and the command zone, in ID order as before. A card in a graveyard watches only with the abilities that work there. Only cards that have one are listed, so a graveyard full of other cards costs a batch nothing more than asking their characteristics once.

**"Whenever you attack with three or more creatures" is `AttackersDeclaredTrigger.at_least`**: it triggers once as attackers are declared, when at least that many of the declared attackers match its Filter. **"Tapped and attacking" is `ReturnToBattlefieldEffect.attacking`**: the card enters attacking, never declared as an attacker (CR 508.4), as a token "that's attacking" does (ADR 0044), and only for the attacking player once attackers are declared (CR 506.3b). **"This creature can't block" is `CantBlockAbility`** (CR 509.1a): `CombatProcedure` never offers it as a blocker. It is no keyword.

`AbilityText` calls the source of such an ability "this card", and its return says "from your graveyard", as for an activated one. On the Encounter Screen nothing is new: the trigger goes on the stack from a card in the graveyard, its "you may pay" is asked in the Info Panel (game ADR 0060), and the card enters attacking as a token does. The Agent's yes or no is simulated, its blockers are only those the decision offers, and the Board Evaluator values a creature that can't block a little less.

## Second addendum: unearth

Scrapwork Mutt says "Unearth {1}{R}". CR 702.84a: "[Cost]: Return this card from your graveyard to the battlefield. It gains haste. Exile it at the beginning of the next end step. If it would leave the battlefield, exile it instead of putting it anywhere else. Activate only as a sorcery." It is the first keyword that works from the graveyard as an activated ability.

**`UnearthAbility` is an `ActivatedAbility` authored with its `mana_cost` alone**, as cycling is (ADR 0059). It makes its own effects, `is_activated_from_graveyard` and `is_sorcery_speed`. Each is saved with it, so a Modification changes them as it changes any activated ability's. Its four effects are built from what was already here, and one thing new:

- `ReturnToBattlefieldEffect` of its source returns the card. **The return now remembers the cards it returned** (`remembers_moved_cards()`), so "it" is the new permanent (`MovedCardsSelection`, engine ADR 0080). No card in Content had an effect reading "them" after a return.
- "It gains haste" is a `CreateContinuousEffect` that lasts `INDEFINITELY`, locked to that permanent.
- "Exile it at the beginning of the next end step" is a delayed trigger (engine ADR 0103): a `StepBeganTrigger` of the end step, whoever's turn it is, bound to the permanent returned.
- **"If it would leave the battlefield, exile it instead" is the new `ExileIfItWouldLeaveEffect`.** It creates an `ExileIfItWouldLeaveReplacementEffect` locked to that permanent, which lasts `INDEFINITELY`. Any move of that permanent from the battlefield to anywhere but exile goes to exile instead (CR 614.1a): a destruction, a sacrifice, 0 toughness, a return to a hand or a library. The move keeps its reason, so regeneration may still replace a destruction. Once the permanent leaves, it is a new object (ADR 0008), which neither the replacement nor the delayed trigger applies to.

Only as a sorcery: it is offered only in its owner's main phase with the stack empty, and, like any ability that works from the graveyard, only while the card is in its owner's graveyard.

`AbilityText` says "Unearth {1}{R}", its cost alone, as for cycling. **It has a Keyword Chip**, by the user's choice. As flashback's, the chip is shown only on a Card Face in a graveyard, where the ability is activated. Its Reminder is "Return this card from your graveyard to the battlefield. It gains haste. Exile it at the beginning of the next end step or if it would leave the battlefield. Unearth only as a sorcery." Its Keyword Icon is a skeletal hand clawing out of a mound. On the Encounter Screen it is clicked in the Graveyard window, as Sanitarium Skeleton's ability is.

**The Agent.** Unearth has a new Timing Tag, `BEFORE_ATTACKING`. Its creature is exiled at the next end step, so it is worth its mana only while it can still attack: it is considered only in its controller's precombat main phase. A FULL Agent then decides by simulation, which sees the attack. A CHEAP Agent never activates abilities.

Left out until a card needs them (ADR 0001): scavenge, embalm, encore and other abilities whose cost exiles their card from the graveyard.
