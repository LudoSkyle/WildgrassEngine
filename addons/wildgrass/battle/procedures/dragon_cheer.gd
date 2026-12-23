## `dragon_cheer` (spec MOV-437): its user's allies get critical stages
## (`effects/dragon_cheer.gd`), "{pokemon} is getting pumped!", as the
## reference's; not one with Focus Energy or Dragon Cheer; "But it failed!"
## with no ally on the field, or when each has one.
extends WgMoveProcedure

const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const _DragonCheer := preload("res://addons/wildgrass/battle/effects/dragon_cheer.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if _BattleTargets.allies_of(battle, user).is_empty() or not targets.any(_calm):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if _calm(target):
			target.add_effect(_DragonCheer.new(battle, target))
			battle.say("wg.battle.focused", {"pokemon": target.name()}, target)
	return true


static func _calm(target: WgBattler) -> bool:
	return target.effect(&"focus_energy") == null
