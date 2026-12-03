class_name DevoidAbility
extends StaticAbility
## The keyword devoid (CR 702.114a): "This object is colorless." A characteristic-defining
## ability (CR 604.3), so it works in every zone, applied in layer 5 before the layer's
## continuous effects (CR 613.3): an effect that sets its colors still does, and an object
## that then loses all its abilities in layer 6 is still colorless. Its mana cost, and so the
## mana it takes to cast, is left as it is (ADR 0075's addendum).


func describe() -> String:
	return "devoid"
