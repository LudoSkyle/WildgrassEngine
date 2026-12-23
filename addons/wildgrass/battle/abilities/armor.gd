## Shell Armor and Battle Armor (feature 33, step 6d), as the reference's:
## no critical hit on the holder, none drawn, unless the move's user
## breaks the mold.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func prevents_critical_hit(user: WgBattler, target: WgBattler, _move: WgMove) -> bool:
	return target == holder and not _BattleAbilities.breaks_the_mold(current_battle, user, holder)
