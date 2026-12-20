## Stench (design 41, batch 40), as the reference's: its holder's move
## hitting another, the holder standing and holding neither King's Rock nor
## Razor Fang, makes the target flinch 1 time in 10 (drawn then), its
## banner first. A move that makes it flinch of its own (Bite) draws again.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## In 1, the chance it makes the target flinch.
const CHANCE := 0.1
## The items that keep it off.
const FLINCH_ITEMS: Array[StringName] = [&"king_s_rock", &"razor_fang"]


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if launcher != holder or move == null:
		return
	if holder.active_item(battle) in FLINCH_ITEMS or not holder.is_alive():
		return
	if battle.random.randf() >= CHANCE:
		return
	show_banner(battle)
	_BattleStatuses.give_status(battle, target, &"flinch", holder, move)
