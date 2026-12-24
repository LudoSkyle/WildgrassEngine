## Intrepid Sword, Dauntless Shield and Supersweet Syrup: as its holder comes
## in, once a battle (`abilities_used` of `battler.gd`), its banner, then:
## - Intrepid Sword: its Attack +1;
## - Dauntless Shield: its Defense +1;
## - Supersweet Syrup: "A supersweet aroma is wafting from the syrup covering
##   {pokemon}!" (66:1750), then the evasion of each foe next to it -1.
##
## Why: Better than the reference: once a battle for the first two too, the
## main games' since Generation IX (the reference: each time it comes in, as with
## the `rules` config's `entry_stage_each_time`);
## the syrup has its line and reaches the foes next to it alone.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")

## The stat of its holder each raises.
const RAISED: Dictionary[StringName, StringName] = {
	&"intrepid_sword": &"attack",
	&"dauntless_shield": &"defense",
}


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	var each_time := battle.rules.entry_stage_each_time and RAISED.has(name)
	if name in holder.abilities_used and not each_time:
		return
	if RAISED.has(name):
		_use(battle)
		_BattleStatuses.change_stage(battle, holder, RAISED[name], 1, holder)
		return
	var foes := _BattleTargets.near(holder, battle.foes_of(holder))
	if foes.is_empty():
		return
	_use(battle)
	battle.say("wg.battle.supersweet_syrup", {"pokemon": holder.name()}, holder)
	for foe in foes:
		_BattleStatuses.change_stage(battle, foe, &"evasion", -1, holder)


func _use(battle: WgBattle) -> void:
	holder.abilities_used.append(name)
	show_banner(battle)
