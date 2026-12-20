## `grass_boost` (design 41, batch 29): Flower Shield, Rototiller, as the
## reference's: the Grass types on the field have their stages raised.
## Flower Shield: the Defense of each one it reaches, not out of reach,
## a stage; "But it failed!" with none. Rototiller: its stages (Attack and
## Special Attack, by Studio's correction table) on each Grass type on
## the ground; "But it failed!" with no Grass type on the field.
## Why: Better than the reference: Flower Shield fails with no Grass type
## to reach, as Rototiller; the reference's test, under a name never
## called, never fails it.
extends WgMoveProcedure


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var shielded := targets.any(
		func(target: WgBattler) -> bool: return _boosted(battle, move, target)
	)
	var grass := battle.fighting().any(
		func(battler: WgBattler) -> bool: return battler.has_type(&"grass")
	)
	if not (shielded if move.effect == &"flower_shield" else grass):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_stats(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if move.effect == &"flower_shield":
		for target in targets:
			if _boosted(battle, move, target):
				_BattleStatuses.change_stage(battle, target, &"defense", 1, user, move)
		return true
	var grounded := battle.fighting().filter(
		func(battler: WgBattler) -> bool: return _boosted(battle, move, battler)
	)
	var raised: Array[WgBattler] = []
	raised.assign(grounded)
	return super(battle, user, move, raised)


## True if `battler`, a Grass type, gets `move`'s stages: not out
## of reach (Flower Shield), on the ground (Rototiller's).
static func _boosted(battle: WgBattle, move: WgMove, battler: WgBattler) -> bool:
	if not battler.has_type(&"grass"):
		return false
	if move.effect == &"flower_shield":
		return battler.effect(&"out_of_reach") == null
	return battle.is_grounded(battler)
