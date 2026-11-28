class_name RevealTopOfLibraryAbility
extends StaticAbility
## "Play with the top card of your library revealed." While a player controls a permanent
## with it, both players' views show the top card of that player's library, and a new top
## card is shown as soon as it is on top (ADR 0054's addendum). Revealing makes it no Known
## Card while it stays there; one that goes from there to its owner's hand stays known to the
## other player (ADR 0057).


func describe() -> String:
	return "play with the top card of your library revealed"
