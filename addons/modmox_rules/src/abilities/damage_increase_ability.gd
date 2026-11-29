class_name DamageIncreaseAbility
extends StaticAbility
## "If a [sources] source would deal [noncombat] damage to [recipients], it deals that much
## damage plus [amount] instead" (CR 614.1a), as Cindercast Cuirass's Emblem says with "a
## source you control", "noncombat" and "a permanent or player". A static ability of a
## permanent on the battlefield, or of an Emblem, whose abilities work from the command zone
## (CR 114.4): while it is there it generates a replacement effect that applies to each damage
## event it matches, one at a time. The damage dealt instead is not increased by it again
## (CR 616.2). Its "you" is its controller.
# Later: "double that damage", once a card has one.

## Only damage from sources this matches; null means any source.
@export var sources: MmFilter = null
## Only damage to recipients this matches; null means any permanent or player.
@export var recipients: MmFilter = null
## Only noncombat damage.
@export var is_noncombat_only: bool = false
## How much more damage is dealt.
@export var amount: int = 1


## The replacement effect this ability generates while it works.
func replacement() -> DamageIncreaseReplacementEffect:
	var effect: DamageIncreaseReplacementEffect = DamageIncreaseReplacementEffect.new()
	effect.sources = sources
	effect.recipients = recipients
	effect.is_noncombat_only = is_noncombat_only
	effect.amount = amount
	return effect


func describe() -> String:
	return "damage increase"
