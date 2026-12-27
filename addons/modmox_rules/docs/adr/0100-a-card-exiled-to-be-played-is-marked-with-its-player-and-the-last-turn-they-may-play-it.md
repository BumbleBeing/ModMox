# A card exiled to be played is marked with its player and the last turn they may play it

Clockwork Percussionist says "When this creature dies, exile the top card of your library. You may play it until the end of your next turn." It is the first card that lets a player play a card from exile other than an Adventurer card on an adventure (ADR 0078).

**"Exile the top card of your library" is `ExileTopOfLibraryEffect`**, as `MillEffect` is for the graveyard: each selected player exiles the top cards of their library, face up, top card first, and the ability remembers them for `MovedCardsSelection` (ADR 0080), so the next effect can say "it".

**"You may play it until the end of your next turn" is `MayPlayExiledEffect`.** It marks each card it selects in exile with the player who may play it, the ability's controller, and the last Game Turn they may: `MmGameObject.playable_by_player_id` and `playable_through_game_turn`, set by a `PlayPermittedEvent`. "Your next turn" is two Game Turns on when it is that player's turn now and the next one otherwise, since two players take turns about. With `duration` THIS_TURN it is "You may play it this turn", the Game Turn it resolves in. Nothing ends the mark: once its turn is past it permits nothing, and a card that leaves exile is a new object without it (ADR 0008).

Marking the card was chosen over keeping a list of permissions in the game state. It is how an Adventurer card on an adventure is marked, the card is what the player looks at, and a copy of the state copies it with the object.

**`TurnProcedure` offers a marked card to its player as it would offer one in the hand.** A land is a land play, offered after the hand's and only while they have a land play left (CR 305.2); anything else is a cast, offered with the cards on an adventure in the order of their IDs, with its usual timing and for its mana cost, less any reduction. Neither changes the index of an action offered before, so a Decision Log replays as it did (ADR 0010, 0012). The other player is never offered it.

**The views show the mark**, since exile is public: `MmObjectView.playable_by_player_id` and `playable_through_game_turn`. The Encounter Screen clicks the card in the Exile window and says until when (game ADR 0101).

**The Agent needs nothing new.** A marked card is one more cast or land play among its priority actions, and its Timing Tags come from the card as they would in the hand.

`AbilityText` says "exile the top card of your library" and "You may play it until the end of your next turn" (or "this turn").

Left out until a card needs them: a card of another player's played this way, which would enter under its player's control (CR 108.3); "cast" rather than "play"; and paying a cost other than the card's mana cost.

## Addendum: "your next turn" is fixed only as that turn begins (ADR 0117)

Time Walk brought extra turns, so a player's next turn is no longer always two Game Turns on in their own turn and one in the other player's. A card exiled with "You may play it until the end of your next turn" and then followed by Time Walk can be played in the extra turn and not in the turn after it.

So "your next turn" is no longer counted ahead. `MayPlayExiledEffect` marks the card through `MmGameObject.THROUGH_NEXT_TURN`, a number no Game Turn reaches, so the card can be played until that turn has begun. As each turn begins, the `TurnStartedEvent` fixes the mark of every card in exile its player may play to that turn's Game Turn, whether it is an extra turn or not. From then on the mark works as before, and it permits nothing once that turn is over. "This turn" is still the Game Turn it resolves in.

The views show the same number, so the Encounter Screen still says "your next turn" until the turn begins and "this turn" during it (game ADR 0101).

Counting the mark in its player's Turn Numbers was considered. It would have meant a second field for "this turn" in the other player's turn, and new checks in the views and the Encounter Screen. Fixing the Game Turn as the turn begins changes only the event that begins it.
