# What a spell divides among its targets is divided as it is cast and kept on the spell

Storm the Seedcore says "Distribute four +1/+1 counters among up to four target creatures you control." Monstrous Onslaught says "Monstrous Onslaught deals X damage divided as you choose among any number of target creatures, where X is the greatest power among creatures you control as you cast this spell." Both divide an amount among their targets, which the rules have the caster announce as the spell is cast, each target given at least one (CR 601.2d).

**What is divided belongs to the word "target"**, as `TargetRequirement.divided`, an `MmValue`. Null means nothing is divided. It is read once that requirement's targets are chosen, and its number then is the whole of what is divided: Monstrous Onslaught's X is the greatest power as it is cast, so a pump in response changes nothing. Since each target must have at least one, the `ChooseTargetsDecision` lets no more targets be chosen than there is to divide (`TargetChoice`), so six damage takes at most six targets, and none at all with no creature to give it. Only an "up to" requirement may divide for now; an exact number waits for a card (ADR 0001).

**The division is asked right after those targets, before any cost** (`CastProcedure`). With two targets or more the caster answers a `DivideAmongTargetsDecision`: one amount for each target, in the order chosen, each at least one, adding up to the whole. One target is given it all, and nothing is asked; no target divides nothing. The decision says whether damage or counters are divided, the counters' kind, and for damage how much is lethal to each target, so the Encounter Screen and the Agent need not work them out. The cast can be canceled while it is asked, as any step of a cast can (CR 728).

**The shares are kept on the spell.** A `DivisionChosenEvent` records them as `MmGameObject.divided_shares`, one in the place of each target among its targets (ADR 0014) and 0 in every other place, as `XChosenEvent` keeps X. They go with the spell into its effect context (`MmEffectContext.divided_share()`), its view, its copies (CR 707.10), its replays and its fingerprint.

**A divided effect gives each target its own share.** `PutCountersEffect` and `DealDamageEffect` have `is_divided`: each recipient gets the share it was given, and `amount` is not read. Divided damage is dealt all at once, as one batch. A target that has become illegal by the time the spell resolves is not affected (CR 608.2b), and its share is lost, not handed to the others.

**`GreatestPowerValue`** is "the greatest power among [selection]", 0 when it finds nothing.

`AbilityText` words them "distribute four +1/+1 counters among up to four target creatures you control" and "[it] deals X damage divided as you choose among any number of target creatures, where X is the greatest power among creatures you control as you cast this spell".

**The Agent** gives one to each target, as it must, then divides damage as it divides combat damage, lethal to the most valuable first and the rest onto the most valuable still standing, and puts the rest of the counters on its most valuable target. Which targets to choose it weighs by simulation, with the cast played out by CHEAP Agents, which divide the same.

A Value or Selection that read a share was rejected: a Value is one number for the whole effect, and the share differs from one recipient to the next. Keeping the shares on the requirement's decision alone was rejected too, since the spell resolves long after the decision is gone, and a copy of it must divide the same.

Left out until a card needs them (ADR 0001): dividing among an exact number of targets. A triggered ability that divides among its targets came with Quirion Beastcaller (second addendum), and dividing among players with Forked Bolt (third addendum).

## Addendum: overloaded, each one found gets all of it

The Overloaded Mod accepts any instant or sorcery, and overload changes "target" to "each" (CR 702.96b, ADR 0014), so an overloaded spell that divides has no targets to divide among. The user ruled that it acts as though each thing it finds were the only target chosen, and so gets the whole amount. Overloaded Storm the Seedcore puts four +1/+1 counters on each creature you control. Overloaded Monstrous Onslaught deals X damage to each creature, its own controller's too.

The whole is still read as the spell is cast. Once its targets would have been chosen, `CastProcedure` reads what each overloaded requirement would have divided, and an `OverloadedAmountsEvent` keeps it as `MmGameObject.overloaded_amounts`, one for each overloaded requirement by its number. So Monstrous Onslaught's X is fixed then, as its card says. The amounts go with the spell as its shares do: into its effect context, its copies, its replays and its fingerprint. A divided effect whose recipients are an `OverloadedSelection` gives each one found that whole (`MmEffectContext.divided_share_of()`). Nothing is asked.

`AbilityText` words them as the whole amount: "Put four +1/+1 counters on each creature you control" and "Monstrous Onslaught deals X damage to each creature, where X is the greatest power among creatures you control as you cast this spell".

Refusing such spells in the Overloaded Mod was rejected by the user, and so was dividing among everything found.

## Second addendum: a triggered ability divides as it is put on the stack

Quirion Beastcaller says "When this creature dies, distribute X +1/+1 counters among any number of target creatures you control, where X is the number of +1/+1 counters on this creature." Putting a triggered ability on the stack chooses its targets as a cast does, and divides among them as a cast does (CR 603.3d, 601.2d).

**`TriggerProcedure` divides as `CastProcedure` does**, right after that requirement's targets are chosen: the amount is read then, one target is given it all unasked, no target divides nothing, and two or more ask its controller the same `DivideAmongTargetsDecision`. The steps are shared in `TargetChoice` (`begin_division()`, `division_decision()`, `perform_division()`), so a spell and a trigger cannot drift apart. The shares are kept on the triggered ability as on a spell, and it resolves as a divided spell does. Nothing in it can be canceled, as nothing in putting a trigger on the stack can.

**What is divided is read from the ability as it goes on the stack**, so X is fixed then. Beastcaller's X counts the counters on the creature as it last existed (`SourceSelection.is_as_it_last_existed`), since it is in the graveyard by then.

**Nothing to divide chooses no targets, unasked.** With X = 0 no target can be given one, so a trigger's "up to" asks nothing and chooses none, as one with no legal target does (ADR 0014); the ability still goes on the stack and does nothing. A spell is still asked, so its caster may cancel.

The Encounter Screen and the Agent answer the decision as they do for a spell: the Info Panel offers no Cancel for a trigger, and the Agent gives one to each target and the rest of the counters to its most valuable.

`AbilityText` words it "When this creature dies, distribute X +1/+1 counters among any number of target creatures you control, where X is the number of +1/+1 counters on this creature." A trigger dividing damage would still be worded "as you cast this spell"; that waits for a card (ADR 0001).

## Third addendum: players among the targets

Forked Bolt says "Forked Bolt deals 2 damage divided as you choose among one or two targets." Its targets are any target (CR 115.4), so a player may be one of them, or both players may be.

**An "up to" requirement among players and permanents now offers players**, first and in ID order, as `TargetRequirement.legal_targets()` lists them. The `ChooseTargetsDecision` names them as it names permanents, and the same player can't be chosen twice (CR 115.3). "One or two targets" is still an "up to two" with `least` 1 (engine ADR 0014's third addendum).

**What is lethal to a target player is the life they have**, at least one, since a player with 0 life or less loses (CR 704.5a), as a creature's is its toughness less the damage marked on it. The `DivideAmongTargetsDecision` carries it, so the Encounter Screen and the Agent need not work it out.

Nothing else changed. The shares are kept by place, so a player's goes with the spell, its copies, its replays and its fingerprint as a creature's does. Each target still legal is dealt its share as the spell resolves, all of it in one batch, and a creature gone by then loses its share while the player keeps theirs (CR 608.2b). One target is given it all, unasked, and two are asked the division even when each can only be given one, as Storm the Seedcore with four targets is. Overloaded, Forked Bolt deals 2 damage to each creature and each player, as this ADR's first addendum says.

`AbilityText` words it "Forked Bolt deals 2 damage divided as you choose among one or two targets": "any target" names no noun, so neither do "one or two targets".

**The Agent** weighs which targets to choose by simulation, as it did, now with players among them. A CHEAP Agent aims, as it aims a single target, at the other side's most valuable creatures and then at the other player. In a division a player counts after every creature, so what is left once each creature has lethal damage goes onto the player.

A triggered ability would divide among players the same way, through the same `TargetChoice` steps, though no card does yet. Still left out until a card needs it (ADR 0001): dividing among an exact number of targets.
