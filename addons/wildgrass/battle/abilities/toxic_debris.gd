## Toxic Debris, as the reference's: each physical blow of another's move on
## its holder, still standing, lays a layer of Toxic Spikes on the opposing
## side: its banner, then the move's words; nothing, unsaid, with two.
extends WgAbilityEffect

const _ToxicSpikes := preload("res://addons/wildgrass/battle/effects/toxic_spikes.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	var side := 1 - holder.side
	if move.category != WgMove.Category.PHYSICAL or _ToxicSpikes.full(battle, side):
		return
	show_banner(battle)
	_ToxicSpikes.lay(battle, side)
