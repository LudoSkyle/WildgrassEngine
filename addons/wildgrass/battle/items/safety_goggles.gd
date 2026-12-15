## Safety Goggles (feature 33, step 6e): another's powder move, status
## moves too, doesn't affect the holder, "It doesn't affect {pokemon}...",
## as the main games (the reference: only a weather's damage, Effect Spore
## and Rage Powder's draw).
extends WgItemEffect


func on_move_ability_immunity(
	_battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	return target == holder and user != holder and move.has_flag(&"powder")
