# An Activation Restriction may be a condition, and the game state keeps what died this turn

Cult Conscript brought the first activated ability offered only while something about the game holds: "{1}{B}: Return this card from your graveyard to the battlefield. Activate only if a non-Skeleton creature died under your control this turn." (CR 602.5b). Its return works from the graveyard (ADR 0094). It is also the first card that asks what died this turn.

**"Activate only if [condition]" is `ActivatedAbility.condition`, an Activation Restriction beside the others** (ADR 0036): once each game or each turn, only as a sorcery, only while attached. It is an `MmCondition`, null for none, asked with the ability's activator as the controller and its source as the source, by `ActivatedAbility.is_condition_met()`. `TurnProcedure._may_activate()` asks it at priority, and `ManaPayment.pays_while_paying()` asks it of a mana ability, so a mana ability whose condition does not hold pays for nothing. It is asked as the ability is offered, not again as it resolves: once activated, the ability resolves whatever has happened since (CR 602.5b restricts activating only). The field is saved with the ability, so a Modification could change it, as it could the other restrictions.

**"A [filter] died [under whose control] this turn" is a Condition, `DiedThisTurnCondition`**, with a `filter` and a `whose`, as a dies trigger has (`ZoneChangeTrigger`). It is true while a permanent put into a graveyard from the battlefield this turn matches the filter and was controlled by `whose`, relative to the ability's controller, each seen as it last existed on the battlefield (CR 608.2h). So Cult Conscript's own death never counts, since it was a Skeleton, and a creature that was exiled or returned to its owner's hand never died (CR 700.4). A token dies too: it goes to the graveyard before state-based actions take it away (CR 111.7, 704.5d). "Died" is said of creatures, so the filter names one; the condition itself does not check, so the words and the rule stay in the filter.

**What died this turn is kept on the game state.** `MmGameState` keeps the ID of each permanent put into a graveyard from the battlefield this turn, recorded by `ZoneChangeEvent` as it is applied, in order. `died_this_turn()` lists them, each found as it last existed with `object_or_last_known()`, since a departed object is frozen and kept (`record_departure()`). `TurnStartedEvent` clears the list, so "this turn" includes the other player's. It is copied with the state and in the fingerprint, as ability resolutions are (ADR 0056), which this follows. Scanning the event log back to the turn's start was the alternative: it needs no new state, but nothing in the rules reads the event log, which is how the outside world learns what happened (conventions, hard rule 6).

`AbilityText` prints the condition as Oracle does, after the other restrictions: "Activate only if a non-Skeleton creature died under your control this turn.", and "Activate only as a sorcery and only if a creature died this turn." when there are two. It is no keyword, so it has no Keyword Chip, Reminder or Keyword Icon. On the Encounter Screen nothing changes: the ability is clicked where it works, and is simply not offered while the condition does not hold.

The Agent needed nothing. It picks from the engine's legal actions, so it sees the ability only while the condition holds, and its simulation weighs the creature returned as any other activation. Cult Conscript's return has no Timing Tag of its own, so it is considered whenever it is offered.

Left out until a card needs them (ADR 0001): a count of what died ("if two or more creatures died this turn"), and "died this turn" for noncreature permanents. Morbid as an intervening "if" of a triggered ability came later with this same condition, as Sabertooth Mauler's "if a creature died this turn", and so did a Value for the number that died, in the last addendum below.

## Addendum: whether a player attacked this turn

Mardu Skullhunter brought raid: "When this creature enters, if you attacked this turn, target opponent discards a card." Raid is an ability word, with no rules meaning of its own (CR 207.2c); what it marks is an intervening "if" (CR 603.4).

**"If you attacked this turn" is a Condition, `AttackedThisTurnCondition`**, with no fields. It is true while the controller of the ability that asks declared one or more attackers this turn (CR 508.1). A creature put onto the battlefield attacking was never declared, so it never attacked (CR 508.4), and a player who declared no attackers did not attack.

**Whether each player attacked this turn is kept on the player**, as the spells they cast and cards they drew this turn are: `MmPlayer.has_attacked_this_turn`, set by `AttackersDeclaredEvent` as it is applied, which is only performed when at least one attacker is declared, and cleared with the player's other counts as each turn begins (`reset_turn_counters()`). It is copied with the player and in the fingerprint. `MmCombat` was the other place it could live, but it forgets its attackers once combat ends and keeps those put onto the battlefield attacking beside the declared ones, which never attacked; its note saying raid would need the two told apart now says where the answer is kept instead.

`AbilityText` prints the condition as Oracle does, "if you attacked this turn", and leaves the ability word off: it has no meaning (CR 207.2c), and Card Faces leave reminder words off too (ADR 0023). It is no keyword, so it has no Keyword Chip.

The Agent needed a Timing Tag, `AFTER_ATTACKING`: a permanent spell with an "enters" triggered ability of its own whose intervening "if" is this condition is considered only in its controller's postcombat main phase. Cast before combat, its ability would never trigger; the Monte Carlo search alone would not reliably hold it back, since a Rollout from the first main phase need not cast it later. The tag is worked out from the card's abilities, so a Modification that changes the condition changes the tag.

Left out until a card needs them (ADR 0001): "if you attacked with N or more creatures this turn", "if a creature attacked this turn" said of the other player, and raid on an activated ability (this same condition would serve, as it does for the spell Chart a Course's "unless you attacked this turn").

## Addendum: how many permanents a player sacrificed this turn

Sawblade Skinripper brought "At the beginning of your end step, if you sacrificed one or more permanents this turn, this creature deals that much damage to any target."

**"The number of permanents [players] sacrificed this turn" is a Value, `PermanentsSacrificedThisTurnValue`**, with a `players` Selection, added up over each player selected, as `CardsDrawnThisTurnValue` and `LifeGainedThisTurnValue` are. "If you sacrificed one or more permanents this turn" is a `ValueAtLeastCondition` of it with an amount of 1, so it needs no condition of its own. As Skinripper's intervening "if" (CR 603.4) it is asked as the end step begins, so nothing sacrificed during the end step makes it trigger, and again as the ability resolves. "That much damage" is the same Value as the damage's amount, read as the ability resolves.

**What each player sacrificed this turn is counted on the player**, beside their other counts: `MmPlayer.permanents_sacrificed_this_turn`, counted by `ZoneChangeEvent` as it is applied, for the permanent's controller, whenever a permanent leaves the battlefield because it was sacrificed, wherever it goes. A replacement effect that exiles it instead still leaves it sacrificed (CR 701.21a). A cost and an effect sacrifice alike, and a token is a permanent sacrificed too (CR 111.7). A permanent destroyed, or put into a graveyard for having no toughness (CR 704.5f), was not sacrificed. The count is cleared with the player's other counts as each turn begins, and copied with the player and in the fingerprint. The list of what died this turn could not serve: a permanent sacrificed and exiled instead never died, and a destroyed one died without being sacrificed.

`AbilityText` prints the condition as Oracle does, "if you sacrificed one or more permanents this turn", and the Value "the number of permanents you sacrificed this turn", so Skinripper's "deals that much damage to any target" reads "deals damage to any target equal to the number of permanents you sacrificed this turn" (ADR 0023).

The Agent needed nothing. The end step's trigger asks only its target. Skinripper's "{2}, Sacrifice another creature or enchantment: Put a +1/+1 counter on this creature." has no Timing Tag, so it is weighed whenever it is offered, and the simulation sees a creature that a spell on the stack is about to destroy as worth less than the counter: its Agent test sacrifices that creature in answer to the spell, and keeps it when no spell threatens it.

Left out until a card needs them (ADR 0001): counting the sacrifices of one kind ("if you sacrificed a Food this turn"), and a count kept for the turn of anything else that left the battlefield.

## Addendum: how many spells a player cast this turn

Reverberating Summons brought "At the beginning of each combat, if you've cast two or more spells this turn, this enchantment becomes a 3/3 Monk creature with haste in addition to its other types until end of turn."

**"The number of spells [players] have cast this turn" is a Value, `SpellsCastThisTurnValue`**, with a `players` Selection. It reads the count each player already keeps for "your second spell each turn" (`MmPlayer.spells_cast_this_turn`, `SpellCastTrigger.nth_each_turn`), so it needs no new state: every spell they cast this turn, from wherever they cast it (CR 601.2i), and never a copy, which is not cast (CR 707.10). "If you've cast two or more spells this turn" is a `ValueAtLeastCondition` of it, here an intervening "if" asked as each combat begins, the other player's too.

The Summons becomes a creature through four `CreateContinuousEffect`s on itself until end of turn: the creature card type added (CR 205.1b, ADR 0091), the Monk subtype added, base power and toughness set to 3/3, and haste gained. `AbilityText` says them in that order as one clause, "this enchantment becomes a 3/3 Monk creature with haste until end of turn", and leaves "in addition to its other types" unsaid, as it leaves Destiny Spinner's "It's still a land." unsaid.

`AbilityText` prints the condition "if you've cast two or more spells this turn", and the Value "the number of spells you've cast this turn".

The Agent needed nothing: its Agent test, holding two spells costing {0} with the Summons on the battlefield, casts both in its first main phase and attacks with the Monk.

Left out until a card needs them (ADR 0001): counting only spells of a kind ("two or more noncreature spells"), as `CastAnotherSpellThisTurnCondition`'s filter does for one.

## Addendum: whether a permanent left the battlefield this turn

Renegade Rallier brought revolt: "When this creature enters, if a permanent left the battlefield under your control this turn, return target permanent card with mana value 2 or less from your graveyard to the battlefield."

**The game state keeps what left the battlefield this turn**, beside what died: `ZoneChangeEvent` records every permanent moving from the battlefield, for any zone, tokens too (`MmGameState.record_leaving_battlefield()`), and `TurnStartedEvent` clears it with the deaths. It is copied with the state and the fingerprint lists it. What died is a part of it, kept on its own, since "died" asks only about the graveyard.

**"A [filter] left the battlefield [under whose control] this turn" is `LeftBattlefieldThisTurnCondition`**, with a `filter` (null for any permanent) and `whose`, read as `DiedThisTurnCondition` reads its record: each permanent seen as it last existed on the battlefield (CR 608.2h). Here it is the intervening "if" of an enters trigger (CR 603.4), so with nothing gone the ability doesn't trigger.

`AbilityText` prints "if a permanent left the battlefield under your control this turn", and leaves the ability word "Revolt" unsaid, as it leaves raid's.

The Agent needed nothing: the trigger does what the simulation shows. It doesn't make a permanent leave on purpose, such as cracking a Clue, only to turn revolt on.

## Addendum: how many creatures died under a player's control this turn

Callous Sell-Sword says "This creature enters with a +1/+1 counter on it for each creature that died under your control this turn." **`DiedThisTurnValue` counts the creatures in `MmGameState.died_this_turn()`**, the record this ADR made, each seen as it last existed on the battlefield: a creature then, controlled by the player `whose` names, and matching its filter if it has one. A token counts, since it died before it ceased to exist; one a replacement sent to exile never died. The record is the turn's, so a new turn counts from none. `AbilityText` says "for each creature that died under your control this turn". The Agent needs nothing new: its simulation sees the counters it enters with.
