## `magnet_rise` (design 39): Magnet Rise, as the reference's: its user
## floats (`effects/magnet_rise.gd`), "{pokemon} levitated with
## electromagnetism!". It fails, "But it failed!", under Gravity, or on a
## user held down already: floating, rooted (Ingrain), smacked down, or
## holding an Iron Ball that works.
extends WgMoveProcedure

const _MagnetRise := preload("res://addons/wildgrass/battle/effects/magnet_rise.gd")
## The effects it fails on.
const HELD_BY: Array[StringName] = [&"magnet_rise", &"ingrain", &"smack_down"]


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if (
		_BattleField.has_gravity(battle)
		or targets.all(func(target: WgBattler) -> bool: return _held(target, battle))
	):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		target.add_effect(_MagnetRise.new())
		battle.say("wg.battle.magnet_rise", {"pokemon": target.name()}, target)
	return true


## True if `target` can't float now: one of `HELD_BY` on it, or an Iron
## Ball that works.
static func _held(target: WgBattler, battle: WgBattle) -> bool:
	if target.active_item(battle) == &"iron_ball":
		return true
	return HELD_BY.any(func(held: StringName) -> bool: return target.effect(held) != null)
