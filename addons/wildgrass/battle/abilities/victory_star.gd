## Victory Star (design 41, batch 31), as the reference's: it reaches
## allies (`reaches_allies()`), and the moves of its holder and of its
## side's Pokémon on the field are 1.1 times as accurate.
extends WgAbilityEffect

const FACTOR := 1.1


func chance_of_hit_multiplier(user: WgBattler, _target: WgBattler, _move: WgMove) -> float:
	return FACTOR if user.side == holder.side else 1.0


func reaches_allies() -> bool:
	return true
