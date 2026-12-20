## Snatch's (design 41, batch 20), as the reference's, for the turn:
## `snatch`, its holder waits to steal the next `snatchable` move another
## uses (`snatcher()` of `battle_field.gd`); `snatched`, its holder's move
## was stolen (Dancer copies nothing from it).
extends WgBattleEffect


func _init(effect_name := &"snatch") -> void:
	name = effect_name
	counter = 1
