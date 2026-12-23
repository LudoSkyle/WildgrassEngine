## Mirror Armor, as the reference's: a stage its holder is to lose to
## another, by a move or an ability (Intimidate), is lost by that one in its
## place, its banner first; unless that one breaks the mold. What is sent
## back has no launcher: another Mirror Armor does not send it again. Sticky
## Web's drop goes to who laid it, if still on the field
## (`effects/sticky_web.gd`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_stat_reflection(
	battle: WgBattle, target: WgBattler, _stat: StringName, launcher: WgBattler, _move: WgMove
) -> bool:
	if target != holder or _BattleAbilities.breaks_the_mold(battle, launcher, holder):
		return false
	show_banner(battle)
	return true
