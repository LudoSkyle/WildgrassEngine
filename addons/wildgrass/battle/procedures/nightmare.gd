## `nightmare` (design 41, batch 28): Nightmare, as the reference's: its
## target, asleep (or Comatose), has a nightmare (`effects/nightmare.gd`),
## "{pokemon} began having a nightmare!"; "But it failed!" on one awake or
## having one already.
extends WgMoveProcedure

const _Nightmare := preload("res://addons/wildgrass/battle/effects/nightmare.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(
		func(target: WgBattler) -> bool:
			return not WgBattle.acts_asleep(target) or target.effect(&"nightmare") != null
	):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		target.add_effect(_Nightmare.new())
		battle.say("wg.battle.nightmare", {"pokemon": target.name()}, target)
	return true
