## `curse` (design 39): Curse, as the reference's. From a Ghost type: it
## fails when its targets are all cursed already, else its user loses half
## its HP (one at least, till it faints) and curses each target
## (`effects/curse.gd`), "{pokemon} cut its own HP and put a curse on
## {target}!", past a doll (Substitute). From another type: its user's
## Speed falls a stage, then its Attack and Defense rise one each, whatever
## its target does (Protect, a type, an ability).
extends WgMoveProcedure

const _Curse := preload("res://addons/wildgrass/battle/effects/curse.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if (
		user.has_type(&"ghost")
		and targets.all(func(target: WgBattler) -> bool: return target.effect(&"curse") != null)
	):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func reach(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> StringName:
	if not user.has_type(&"ghost"):
		return &""
	return super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if not user.has_type(&"ghost"):
		_BattleStatuses.change_stage(battle, user, &"speed", -1, user, move)
		_BattleStatuses.change_stage(battle, user, &"attack", 1, user, move)
		_BattleStatuses.change_stage(battle, user, &"defense", 1, user, move)
		return true
	battle.hurt(user, maxi(user.max_hp / 2, 1))
	for target in targets:
		target.add_effect(_Curse.new())
		battle.say(
			at_target("wg.battle.curse", target),
			{"pokemon": user.name(), "target": target.name()},
			user
		)
	return true
