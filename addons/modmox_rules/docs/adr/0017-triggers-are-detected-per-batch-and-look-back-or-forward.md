# Triggers are detected right after each batch of events, looking back or forward

A triggered ability is found the moment its event happens, not later when someone would receive priority (CR 603.2). Right after an event, or a batch of simultaneous events, is applied and logged, the engine checks every working triggered ability against it and records each match as a pending trigger in the game state. The pending triggers go on the stack the next time a player would receive priority, after state-based actions (CR 603.3), in APNAP order with each player ordering their own. Scanning the event log only at that later point was rejected. It would check the game as it is then, so an observer that left the battlefield in between would wrongly miss its trigger, and a permanent that arrived in between would wrongly see an earlier event.

Events that happen at the same moment are performed together as one batch: state-based actions (CR 704.3), all combat damage in a step (CR 510.2), cleanup's damage removal, and an effect's damage to several recipients at once, as in "1 damage to each creature" (CR 120). Draws stay one per batch (CR 121.2). A batch can stop part-way for a replacement choice and carry on later (ADR 0019); triggers are still looked for once, after all of it. Each event in a batch carries the same batch number, and triggers are looked for once, after the whole batch. Leaves-the-battlefield triggers look back in time (CR 603.10a). They check everything that was on the battlefield just before the batch, including what left in it, so a creature that dies alongside others sees them die, and sees its own death. Every other trigger looks at the game after the batch, so permanents entering together see each other (CR 603.6a).

Looking back needs last-known information (CR 608.2h). When an object leaves the battlefield, its characteristics are frozen on it and the engine keeps it, so "that creature's power" and Filters still answer questions about it after it is gone. Every pending trigger records what triggered it ("that player", "that creature") and the Card Identity of its source, so the GUI can point at the card that caused an ability on the stack. An intervening "if" clause is checked both when the ability triggers and when it resolves (CR 603.4).

## Addendum: one event may trigger one ability several times

Brimaz, King of Oreskos, in the Villain deck `brimaz_king_of_oreskos`, says "Whenever Brimaz blocks a creature, create a 1/1 white Cat Soldier creature token with vigilance that's blocking that creature." Such an ability triggers once for each attacking creature its creature blocks (CR 509.3b), and a creature may block several (`BlockAdditionalAbility`, which an effect can grant), so one declaration of blockers may trigger it more than once, each time with another "that creature".

**`MmTrigger.triggering_object_ids()` lists the times an event triggers an ability**, each as the object that time is about ("that creature", 0 for none), and is empty when it does not trigger it. By default it is `matches()` with `triggering_object_id()`, so every other trigger is unchanged. `BlockersDeclaredTrigger` ("Whenever [filter] blocks a creature") gives the attacker of each block declared by a creature its Filter matches, by blocker ID and then attacker ID, whatever order the blocks were declared in. `TriggerDetection` records a pending trigger for each entry, and checks each one's intervening "if" on its own. A once-each-turn limit (ADR 0054's addendum) still lets the ability trigger only once: the first entry whose "if" holds is recorded, and the rest are already among the batch's.

Performing one event for each block instead was rejected. It would need nothing new here, but "Whenever this creature blocks" (CR 509.3a) triggers once however many creatures it blocks, and would then trigger for each, and the declaration every reader of the event log knows (the GUI, the AI, the tests) would become several events. Triggering at most once for each event was rejected too: it is enough while nothing lets a creature block twice, and wrong as soon as something does.

Left out until a card needs them (ADR 0001): "Whenever [a creature] blocks" (CR 509.3a), which would be a field on `BlockersDeclaredTrigger`, and "becomes blocked (by a creature)" (CR 509.3c-d). The third addendum adds "becomes blocked".

## Addendum: several events of a batch may be one occasion (ADR 0082)

A trigger may say that some events of one batch are one occasion (`MmTrigger.occasion_of()`), and those trigger an ability once, for the first of them, as once each turn does. One lifelink source's damage to several recipients at once is one life gain (CR 119.9), so "Whenever you gain life" triggers once for it.


## Addendum: a trigger for each creature that attacks, and for each that becomes blocked

Raid Bombardment says "Whenever a creature you control with power 2 or less attacks, this enchantment deals 1 damage to the player or planeswalker that creature is attacking." Unlike "one or more creatures attack", which is one event and one trigger (CR 603.2c), "a creature attacks" triggers once for each creature declared that matches (CR 508.3a). Tormentor's Helm says "Whenever equipped creature becomes blocked, it deals 1 damage to defending player.", which triggers once for the attacker, however many creatures block it (CR 509.3c).

**Both are `triggering_object_ids()` of the one declaration**, as "blocks a creature" is. `AttackersDeclaredTrigger.is_each` gives each attacker declared that matches, by ID, each as "that creature"; without it the trigger is as before. `BlockersDeclaredTrigger.is_becomes_blocked` turns its Filter onto the attackers, and gives each attacker blocked that matches, once, by ID. The equipped creature is an `IsInSelectionFilter` of `AttachedToSelection`, as Two-Handed Axe's "Whenever equipped creature attacks" is, and the Helm's "it deals" is `DealDamageEffect.source` as `TriggeringObjectSelection`: the creature deals the damage, not the Helm.

**"Defending player" and "the player that creature is attacking" are one `DefendingPlayerSelection`**: the player `MmCombat` holds as defending once attackers are declared, and no one outside combat (CR 506.2). One on one with no planeswalkers (game ADR 0040, ADR 0001), every attacker attacks the defending player, so Raid Bombardment's planeswalker words drop and its "player that creature is attacking" is the same player; `AbilityText` words it so under an `is_each` attack trigger, and "defending player" otherwise.

The Agent needs nothing of its own: the simulation plays out the triggers as attackers and blockers are declared, and sees the damage.


## Addendum: a trigger for each block a creature is in, as the blocker or the attacker

The Sluggish Hex gives its creature "Whenever this creature blocks or becomes blocked by a creature, that creature gains first strike until end of turn." "Blocks a creature" triggers once for each attacker it blocks (CR 509.3b), and "becomes blocked by a creature" once for each creature that blocks it (CR 509.3d), so together they trigger once for each block the creature is in, whichever side of it the creature is on.

**`BlockersDeclaredTrigger.is_or_becomes_blocked_by` gives the other creature of each block a creature that matches is in**, as `triggering_object_ids()` of the one declaration: the attacker of a block a matching creature made, and the blocker of a block of a matching attacker, by blocker ID and then attacker ID. A block of two matching creatures triggers it once for each. It is never set with `is_becomes_blocked`. "Becomes blocked by a creature" alone stays out until a card needs it (ADR 0001). `AbilityText` words it as Oracle does: "Whenever this creature blocks or becomes blocked by a creature".

The Agent needs nothing of its own: the simulation plays out the trigger as blockers are declared, and sees the first strike in the damage that follows.
