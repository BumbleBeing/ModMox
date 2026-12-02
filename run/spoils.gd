class_name Spoils
extends RefCounted
## What a win paid (game glossary; milestone 18, ADR 0039): the gold, the Run Cards added to
## the Collection and, now and then, an Item put in the Satchel (milestone 24). Paid the moment
## the win is counted; the Spoils screen only shows it.

var gold: int = 0
var cards: Array[MmRunCard] = []
## The Potion, Mod or Armor paid, or null.
var item: Resource = null
