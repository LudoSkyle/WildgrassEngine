## `shell_side_arm`: `basic`; physical, and making contact, when its user's
## Attack against its target's Defense beats its Special Attack against the
## Special Defense, each with its stages; special on a tie. The move played
## is a copy of it with that category.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	return super(battle, user, struck_as(user, targets[0], move), targets)


## `move` as it strikes `target`: a copy, physical or special.
static func struck_as(user: WgBattler, target: WgBattler, move: WgMove) -> WgMove:
	var played := move.duplicate() as WgMove
	var flags := move.flags.duplicate()
	flags.erase(&"contact")
	played.category = WgMove.Category.SPECIAL
	if (
		_share(user, &"attack", target, &"defense")
		> _share(user, &"special_attack", target, &"special_defense")
	):
		played.category = WgMove.Category.PHYSICAL
		flags.append(&"contact")
	played.flags = flags
	return played


## `user`'s `attack` over `target`'s `defense`, their stages counted.
static func _share(
	user: WgBattler, attack: StringName, target: WgBattler, defense: StringName
) -> float:
	return (
		user.basis(attack)
		* _BattleFormulas.stage_factor(user.stages.get(attack, 0))
		/ maxf(
			target.basis(defense) * _BattleFormulas.stage_factor(target.stages.get(defense, 0)), 1.0
		)
	)
