## `tar_shot` (spec MOV-443), as the reference's: its stages (the move's
## data, Speed by -1), then the Fire type hits its target twice as hard
## (`effects/tar_shot.gd`), once however many times it lands, unsaid; not
## one behind a doll its move meets.
extends WgMoveProcedure

const _TarShot := preload("res://addons/wildgrass/battle/effects/tar_shot.gd")


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if target.effect(&"tar_shot") == null and not _Substitute.meets(user, target, move):
			target.add_effect(_TarShot.new(battle))
	return true
