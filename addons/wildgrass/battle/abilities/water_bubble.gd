## Water Bubble (feature 33, step 6e''a), as the reference's: burns kept
## off and cured as Immunity keeps poison (`status_immunity.gd`, "{pokemon}
## cannot be burned!", 19:270); the holder's Water moves hit with twice its
## attack; Fire moves on it × 0.5, unless their user breaks the mold (the
## reference halves its defense instead, which doubles them).
extends "res://addons/wildgrass/battle/abilities/status_immunity.gd"


func attack_multiplier(
	user: WgBattler, _target: WgBattler, move: WgMove, _stat: StringName
) -> float:
	return 2.0 if user == holder and move.type == &"water" else 1.0


func base_power_multiplier(user: WgBattler, target: WgBattler, move: WgMove, _power: int) -> float:
	if target != holder or move.type != &"fire":
		return 1.0
	return 1.0 if _BattleAbilities.breaks_the_mold(current_battle, user, holder) else 0.5
