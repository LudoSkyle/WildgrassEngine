## Keen Eye (feature 33, step 6d) and Hyper Cutter (step 6e), as the
## reference's: another's move can't lower the holder's accuracy (Keen
## Eye) or Attack (Hyper Cutter), its banner, then "{pokemon}'s accuracy
## was not lowered!" (19:207) or "{pokemon}'s Attack was not lowered!"
## (19:201), unless that one breaks the mold. Keen Eye's moves ignore the
## target's evasion (`battle_formulas.gd`). Big Pecks (design 41, batch
## 36) keeps the Defense: "{pokemon}'s Defense was not lowered!" (19:204;
## the reference says Hyper Cutter's 19:201). Mind's Eye is Keen Eye, and
## its Normal and Fighting moves hit Ghost types, as Scrappy's
## (`battle_formulas.gd`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## Each one's stat kept, and its words.
const KEPT: Dictionary[StringName, Array] = {
	&"keen_eye": [&"accuracy", "wg.battle.accuracy_not_lowered"],
	&"mind_s_eye": [&"accuracy", "wg.battle.accuracy_not_lowered"],
	&"hyper_cutter": [&"attack", "wg.battle.attack_not_lowered"],
	&"big_pecks": [&"defense", "wg.battle.defense_not_lowered"],
}


func on_stat_decrease_prevention(
	battle: WgBattle,
	target: WgBattler,
	stat: StringName,
	_stages: int,
	launcher: WgBattler,
	_move: WgMove
) -> StringName:
	var kept: Array = KEPT.get(name, [&"", ""])
	if target != holder or stat != kept[0] or launcher == null or launcher == holder:
		return &""
	if _BattleAbilities.breaks_the_mold(battle, launcher, holder):
		return &""
	show_banner(battle)
	battle.say(kept[1], {"pokemon": holder.name()}, holder)
	return PREVENT
