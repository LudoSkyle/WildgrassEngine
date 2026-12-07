## Keen Eye (feature 33, step 6d), as the reference's: another's move
## can't lower the holder's accuracy, its banner, then "{pokemon}'s
## accuracy was not lowered!" (19:207), unless that one breaks the mold.
## Its moves ignore the target's evasion (`battle_formulas.gd`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_stat_decrease_prevention(
	battle: WgBattle,
	target: WgBattler,
	stat: StringName,
	_stages: int,
	launcher: WgBattler,
	_move: WgMove
) -> StringName:
	if target != holder or stat != &"accuracy" or launcher == null or launcher == holder:
		return &""
	if _BattleAbilities.breaks_the_mold(battle, launcher):
		return &""
	show_banner(battle)
	battle.say("wg.battle.accuracy_not_lowered", {"pokemon": holder.name()}, holder)
	return PREVENT
