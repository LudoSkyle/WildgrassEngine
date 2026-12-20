## King's Rock and Razor Fang (held items, batch 4), as the reference's:
## a blow of its holder's move flagged `flinch_item` on another makes the
## target flinch one time in ten, one in five with Serene Grace, the
## item's banner first. Never used up.
extends WgItemEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## In 1, the chance it makes the target flinch.
const CHANCE := 0.1
## In 1, that chance with Serene Grace.
const SERENE_CHANCE := 0.2


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if launcher != holder or move == null or target == holder:
		return
	if not move.has_flag(&"flinch_item"):
		return
	var chance := SERENE_CHANCE if holder.ability == &"serene_grace" else CHANCE
	if battle.random.randf() >= chance:
		return
	show_banner(battle)
	_BattleStatuses.give_status(battle, target, &"flinch", holder, move)
