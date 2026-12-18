## Enigma Berry (design 39), as the reference's: a healing berry
## (`healing_berry.gd`) eaten once a super effective blow of another's move
## hurt its holder, standing, whatever its HP: a quarter of its max HP
## back. Not at a turn's end.
extends "res://addons/wildgrass/battle/items/healing_berry.gd"


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, _launcher: WgBattler, _move: WgMove
) -> void:
	if target == holder and _super_effective(battle):
		eat(battle)


func on_end_turn_event(_battle: WgBattle) -> void:
	pass


## True if the blow just dealt (the action's last) was super effective; a
## one-hit knockout keeps no blow.
func _super_effective(battle: WgBattle) -> bool:
	if battle.blows.is_empty():
		return false
	return float((battle.blows.back() as Dictionary).get("effectiveness", 1.0)) > 1.0
