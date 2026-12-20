## `plus_minus` (design 41, batch 29): Gear Up (Attack and Special
## Attack), Magnetic Flux (Defense and Special Defense), as the
## reference's: each of its user's side with Plus or Minus has them
## raised a stage; none has: nothing, unsaid.
extends WgMoveProcedure

## The abilities it looks for.
const ABILITIES: Array[StringName] = [&"plus", &"minus"]
## The stats each move raises.
const RAISED: Dictionary[StringName, Array] = {
	&"gear_up": [&"attack", &"special_attack"],
	&"magnetic_flux": [&"defense", &"special_defense"],
}


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	return targets.any(_geared)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if _geared(target):
			for stat: StringName in RAISED[move.effect]:
				_BattleStatuses.change_stage(battle, target, stat, 1, user, move)
	return true


static func _geared(target: WgBattler) -> bool:
	return target.ability in ABILITIES
