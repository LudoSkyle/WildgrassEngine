## `fell_stinger` (design 41, batch 9): `basic`; each target its blow made
## faint raises its user's Attack by 3, then Moxie's stage (or Chilling
## Neigh's, Grim Neigh's) comes, as the reference's.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Moxie := preload("res://addons/wildgrass/battle/abilities/moxie.gd")

## The stages each faint gives.
const RAISED := 3


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	return targets.any(func(target: WgBattler) -> bool: return not target.is_alive())


func deal_stats(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	for target in targets:
		if target.is_alive():
			continue
		_BattleStatuses.change_stage(battle, user, &"attack", RAISED, user, move)
		var ability := _BattleField.ability_of(battle, user)
		if ability is _Moxie:
			(ability as _Moxie).raise(battle)
	return true
