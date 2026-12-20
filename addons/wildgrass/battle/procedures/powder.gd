## `powder` (design 41, batch 28): Powder, as the reference's: its target
## is covered in powder (`effects/powder.gd`), "{pokemon} is covered in
## powder!"; "But it failed!" on one that has moved this turn or is
## covered already. "It doesn't affect…" a Grass type, as the reference's
## powder moves.
extends WgMoveProcedure

const _Powder := preload("res://addons/wildgrass/battle/effects/powder.gd")
const _Electrify := preload("res://addons/wildgrass/battle/procedures/electrify.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(
		func(target: WgBattler) -> bool:
			return _Electrify.moved(user, target) or target.effect(&"powder") != null
	):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return (target != user and target.has_type(&"grass")) or super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		target.add_effect(_Powder.new())
		battle.say("wg.battle.powder", {"pokemon": target.name()}, target)
	return true
