## `wakeup_slap` (design 41, batch 2), as the reference's: twice the power
## on a target acting asleep (`acts_asleep()` of `WgBattle`), then woken;
## one of Comatose, never asleep, is still said to wake up ("{pokemon}
## woke up!") if it stands.
extends "res://addons/wildgrass/battle/procedures/hit_then_cure.gd"


func doubled(_battle: WgBattle, _user: WgBattler, target: WgBattler) -> bool:
	return WgBattle.acts_asleep(target)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if target.is_alive() and target.status.is_empty() and doubled(battle, user, target):
			battle.say(WgBattle.CURED_WORDS[&"sleep"], {"pokemon": target.name()}, target)
	return super(battle, user, move, targets)
