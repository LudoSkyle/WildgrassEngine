## Happy Hour (design 39), as the reference's: on the field till the battle
## ends, it doubles the money won (`prize()` and the coins picked up, of
## `battle_trainer.gd`).
extends WgBattleEffect


func _init() -> void:
	name = &"happy_hour"
	counter = -1
