## Innards Out (design 41, batch 39), as the reference's: its holder
## fainted by another's move, that one loses the HP the holder had after
## the last move's blow it stood, else as it first came in, unsaid, after
## the holder's banner; not on a user with Magic Guard.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The HP kept; -1 till it first comes in.
var _remains := -1


func on_switch_event(_battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with == holder and _remains < 0:
		_remains = holder.hp


func on_post_damage(
	_battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target == holder and launcher != null and launcher != holder and move != null:
		_remains = holder.hp


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if not _BattleAbilities.hurt_indirectly(launcher):
		return
	show_banner(battle)
	battle.hurt(launcher, _remains if _remains >= 0 else lost)
