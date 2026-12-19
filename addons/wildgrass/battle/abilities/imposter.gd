## Imposter (feature 33, design 39), as the reference's: as the holder
## comes onto the field, not transformed already, it becomes a copy of the
## foe standing in its place opposite (`battle_transform.gd`), even one
## behind a doll: its banner, its picture, then "{pokemon} transformed into
## {target}!". No foe there: nothing, and no new try.
extends WgAbilityEffect

const _BattleTransform := preload("res://addons/wildgrass/battle/battle_transform.gd")


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder or holder.is_transformed():
		return
	var foe := battle.active(1 - holder.side, holder.position)
	if foe == null or not foe.is_alive():
		return
	show_banner(battle)
	_BattleTransform.copy(battle, holder, foe)
