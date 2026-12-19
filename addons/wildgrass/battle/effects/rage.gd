## Rage (design 41, batch 6), as the reference's: while its holder's last
## success is a Rage, each blow of a move it takes, standing, says
## "{pokemon}'s rage is building!" and gives it a stage of Attack; a blow
## after another success ends it. Gone when its holder leaves.
extends WgBattleEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func _init() -> void:
	name = &"rage"


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or move == null:
		return
	var last := holder.last_used(true).get("move") as WgMove
	if last == null or last.effect != &"rage":
		kill()
		return
	battle.say("wg.battle.rage", {"pokemon": holder.name()}, holder)
	_BattleStatuses.change_stage(battle, holder, &"attack", 1)
