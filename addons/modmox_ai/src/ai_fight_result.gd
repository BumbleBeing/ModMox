class_name AiFightResult
extends RefCounted
## What a combat the Combat Oracle ran did.

## The creatures that died or otherwise left the battlefield.
var dead_ids: Array[int] = []
## How much life the defending player lost.
var damage_to_defender: int = 0
## How much life each player lost, by player ID.
var life_lost: Dictionary[int, int] = {}
## The damage marked on each creature in the fight that survived it.
var damage_marked: Dictionary[int, int] = {}
## How many times the other player activated the ability they answered the blocks with, or
## 0 if they answered with none.
var activations: int = 0
## Whether the Combat Oracle's ANSWER_FIGHTS ran out before every answer the other player
## was offered was tried, so the combat may go worse for the AI than this says.
var is_cut_short: bool = false
