## Color Change (design 41, batch 40), as the reference's: another's
## damaging move hitting its holder, still standing, at its last blow, of a
## type the holder doesn't have, makes that type the holder's only one: its
## banner, then "{pokemon} transformed into the {type} type!" (19:899). Not
## a typeless move, nor when the user's Sheer Force took the move's added
## effects off.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if move.category == WgMove.Category.STATUS or not _BattleFormulas.last_blow(battle):
		return
	if move.type.is_empty() or holder.has_type(move.type):
		return
	if (
		launcher.ability == &"sheer_force"
		and battle.procedures.procedure_for(move).has_added_effect(launcher, move)
	):
		return
	show_banner(battle)
	_BattleField.retype(battle, holder, move.type)
