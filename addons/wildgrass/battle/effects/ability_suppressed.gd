## Its holder's ability suppressed (Gastro Acid, design 39, batch 6), as
## the reference's: while it holds, its `ability` reads none (`battler.gd`),
## its ability's effect and every direct read with it. Gone as it leaves
## the field.
extends WgBattleEffect


func _init() -> void:
	name = &"ability_suppressed"


## Passed by Baton Pass, as the reference's.
func on_baton_pass(_battle: WgBattle, _to: WgBattler) -> WgBattleEffect:
	return (get_script() as GDScript).new() as WgBattleEffect
