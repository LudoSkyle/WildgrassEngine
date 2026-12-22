## `water_shuriken`: `multi_hit`, its power and number of blows set by its
## user's form where the `battle` config's `form_moves` says so.
extends "res://addons/wildgrass/battle/procedures/multi_hit.gd"

const _ByForm := preload("res://addons/wildgrass/battle/procedures/by_form.gd")


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var changed := _ByForm.change(battle, user, move)
	return int(changed.get("power", super(battle, user, target, move)))


func blows(battle: WgBattle, user: WgBattler, move: WgMove) -> int:
	var set_blows := int(_ByForm.change(battle, user, move).get("blows", 0))
	return set_blows if set_blows > 0 else super(battle, user, move)
