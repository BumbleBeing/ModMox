# A mana ability's mana cost is paid with a payment of its own, inside the one it pays

Three things in Content have a mana ability with mana in its cost (CR 605.1a):

- Prophetic Prism: "{1}, {T}: Add one mana of any color."
- The land Mod Chromatic, since the 0.1.1 demo: "{4}, {T}: Add {W}{U}{B}{R}{G}."
- The land Mod Prismatic: "{1}, {T}: Add one mana of any color."

ADR 0105 left such an ability out until a card needed it. Until now the engine never offered one, at priority or while paying, but `ManaPayment.can_afford()` still counted its mana as free, so an untapped Prism made a one-mana spell look castable that could not be paid.

**Its mana is paid first, with a payment of its own, made inside the payment it is activated for.** CR 605.3a lets a player activate mana abilities whenever a cost asks for mana, and paying the Prism's {1} is such a cost. So activating it to pay for Hill Giant starts a `ManaPaymentProgress` for the {1} inside the Giant's (`_activation_payment`). While it is made, the Giant's payment hands it every step, its choice and its answer, as it hands ADR 0105's waiting choice; `CastProcedure` and `ResolutionProcedure` drive both alike, unchanged. Once the {1} is paid, the rest of the ability's cost is paid, its choice if it asks one and then {T}, and its mana goes straight to the Giant's cost, as any mana ability's does. The pool's size is read just before the mana is added, so mana the inner payment spent or left over is not taken for the ability's.

**It nests.** The inner payment is a payment like any other, so a second Prism may be activated to pay the first one's {1}. Each payment inside another keeps out the permanents whose {T} the costs around it will pay (`kept_untapped_ids`): the Prism whose {1} it is, and the source whose {T} the outer cost takes, as Mind Stone's for its "{1}, {T}: Draw a card." None of their mana abilities is offered there, so one {T} pays once (CR 107.5).

**`PayManaDecision` says whose mana it is.** `paid_for_source_id` names the permanent whose ability's mana is paid, 0 for any other payment, and `kept_untapped_ids` the permanents kept out, so an Agent planning it counts them as spent and the Info Panel can name it.

**At priority it pays the same way.** `TurnProcedure` holds a payment that owes nothing (`_mana_payment`) in place of ADR 0105's waiting activation: activated through it, a mana ability asks its choice, or its mana, through the same steps, and its mana goes to the pool, since nothing owed takes it. The player keeps priority. It still counts as a cast in progress, so `cancel_cast()` takes it back. A payment that can no longer be finished rewinds, as a stuck cast does.

**It is offered only while its own mana could be paid.** At priority, as any activated ability with mana in its cost is. While paying, as ADR 0072 offers any mana ability, once its mana would pay something still owed, and only if `can_afford()` says its mana could be paid without its own source and the permanents kept out. Whether that leaves the rest of the payment payable is not checked: a player paying by hand may pay into a dead end, as they already may with a Treasure's color, and canceling takes it back.

**`can_afford()` stays exact.** Each source still gives one choice for each way it could pay. One with mana in its cost is set aside instead of adding its mana, and once each source has chosen, those set aside are tried in every order, each paying its cost from the mana there is at that point, the pool's, that of the sources that cost no mana and that of those activated before it, in every way that mana could pay it, and then adding one of its ways to make mana. So:

- two Chromatic lands alone make only their own {W}, although together they would make ten mana for eight,
- four Islands, a Chromatic land and a Prism pay {G}{G}, the Prism paid with a color Chromatic made,
- and a Chromatic land is never tapped for its own {W} and its five colors both.

Improvise's and convoke's mana pays only the cost asked about, never such an ability's (`PAYS_COST_ONLY`). The search is cut short by the most mana there could still be, and by what was already tried, by the mana left and which were activated. A board without such an ability never reaches it.

**The Agent pays with one last but a sacrifice.** `AiPaymentSearch` never weighs one: it looks for a way without, and finds none or a way. `AiPaymentPlanner` ranks it after a mana ability that pays life and before one that sacrifices its source, and in the same place among the sources of a color. Every ranked step is taken only if what would still be owed, with that step's source counted as tapped and its mana cost added, could then be paid; otherwise the next best is. That is what keeps a land with Chromatic from being tapped for its own {W} when only its five colors could pay the {U} owed too. Since the Prism comes after every cheaper source of a color, by the time it is activated what is left is a color none of those makes, and generic mana, and its {1} can be paid with whatever is left. Auto-tap pays with the same planner (game ADR 0031's addendum).

**Left out until a card needs them** (ADR 0001): a mana ability with mana in its cost whose cost also asks a choice; one without {T} activated again while its own cost is paid; weighing one in the search, and counting the colors an untapped Prism could make among the mana a payment leaves; and telling the payment of an ability's mana what the payment around it still owes, which the planner's order makes needless for the cards there are.
