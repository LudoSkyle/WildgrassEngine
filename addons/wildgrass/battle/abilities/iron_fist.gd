## Iron Fist (feature 33, step 6c), as the reference's: the holder's
## punching moves at ×1.2 power.
extends WgAbilityEffect


func base_power_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _power: int) -> float:
	return 1.2 if user == holder and &"punch" in move.flags else 1.0
