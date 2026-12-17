## Its holder's ability suppressed (Gastro Acid, design 39, batch 6), as
## the reference's: while it holds, its `ability` reads none (`battler.gd`),
## its ability's effect and every direct read with it. Gone as it leaves
## the field.
extends WgBattleEffect


func _init() -> void:
	name = &"ability_suppressed"
