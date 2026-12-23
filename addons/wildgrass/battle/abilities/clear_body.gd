## Clear Body (feature 33, step 6c), as the reference's: no stat of the
## holder lowered by another, Intimidate too: its banner and "{pokemon}'s
## stats were not lowered!" (19:198). Unless the launcher breaks the mold.
## With no launcher (Sticky Web), kept too: the reference lets it through.
## White Smoke is its row (design 41, batch 36); Full Metal Body too, but
## a mold breaker doesn't go past it, as the reference's.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_stat_decrease_prevention(
	battle: WgBattle,
	target: WgBattler,
	_stat: StringName,
	_stages: int,
	launcher: WgBattler,
	_move: WgMove
) -> StringName:
	if target != holder or launcher == holder:
		return &""
	if name != &"full_metal_body" and _BattleAbilities.breaks_the_mold(battle, launcher, holder):
		return &""
	show_banner(battle)
	battle.say("wg.battle.stats_not_lowered", {"pokemon": holder.name()}, holder)
	return PREVENT
