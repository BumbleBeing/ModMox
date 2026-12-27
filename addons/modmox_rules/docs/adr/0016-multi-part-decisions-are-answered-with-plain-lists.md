# Multi-part decisions are answered with plain lists

Some decisions choose a subset or divide an amount, so their answers cannot be listed as options and picked by index the way ADR 0012 does for priority, targets and payment. Declaring attackers would need an option for every subset of creatures, and dividing 5 damage among three blockers would need one for every split. These decisions are answered with plain lists of integers instead, which keeps answers plain data for the decision log (ADR 0010):

- Discarding and putting cards on the bottom: a list of object IDs taken from the candidates.
- Declaring attackers: a list of distinct object IDs from the candidates, of any length, holding every one that attacks each combat if able (CR 508.1d). An empty list declares no attackers.
- Declaring blockers: a list of [blocker ID, attacker ID] pairs. Several blockers may block one attacker.
- Dividing combat damage: one amount per recipient, in the decision's order (an attacker's blockers by ID, then the player being attacked if it has trample; or the attackers a blocker blocks, by ID), adding up to the combat damage the creature assigns: its power, or its toughness where an ability says so (ADR 0018's first addendum).
- Surveilling (ADR 0068): two lists of object IDs, the cards put into the graveyard in the order they go, then the cards kept on top, top first. Every card looked at is in exactly one of them.
- Choosing "up to N" targets for one Target Requirement: a list of distinct indexes into the decision's candidates, from none to N long (CR 115.3, 601.2c). Indexes, as a single target's answer is (ADR 0012), because a candidate may be a player as well as an object. With nothing to choose, a trigger's is not asked, while a spell's or an activated ability's still is (ADR 0014).

Each decision lists its candidates, and validation checks every entry against them, so an answer still cannot describe something illegal. This costs a second set of checks for each decision kind, which is the price ADR 0012 avoided for Actions. A division of combat damage with only one possible answer is never asked, so a creature blocked by one creature assigns its damage without asking.

The shapes leave room for planned additions without changing any existing answer. A creature that may block an additional attacker appears in more than one pair. Attacks on more than one player or object would add a target to each attacker. A blocker blocking several attackers has a division decision of its own.
