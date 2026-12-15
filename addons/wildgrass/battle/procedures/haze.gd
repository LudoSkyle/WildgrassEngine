## `haze` (feature 33, step 5d): Haze; every Pokémon on the field, its
## user first, its allies included (as the main games; the reference: its
## foes only), loses its stages, "{pokemon}'s stat changes were removed!";
## it fails when none has any, as the reference's. Clear Smog (the
## sample's `haze` too) hits, then its target loses its stages, never
## failing, as the main games: the reference's `haze` deals it no damage.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if move.category != WgMove.Category.STATUS:
		return super(battle, user, move, targets)
	var all: Array[WgBattler] = [user]
	for other in battle.fighting():
		if other != user:
			all.append(other)
	if not all.any(_staged):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, all)


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if target.is_alive() and _staged(target):
			target.reset_stages()
			battle.say("wg.battle.stats_reset", {"pokemon": target.name()}, target)
	return true


## True if one of `battler`'s stages is not 0.
static func _staged(battler: WgBattler) -> bool:
	return battler.stages.values().any(func(stage: int) -> bool: return stage != 0)
