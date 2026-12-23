## Its holder's ability suppressed by Neutralizing Gas (`battle_gas.gd`): its
## `ability` reads none (`battler.gd`), as Gastro Acid's. Gone with the gas,
## or as it leaves the field; never passed on.
extends WgBattleEffect


func _init() -> void:
	name = &"neutralized"
