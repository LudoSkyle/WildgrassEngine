## `captivate` (Captivate, design 41, batch 24), as the reference's: it
## doesn't affect a target of its user's gender or genderless (a
## genderless user's works), nor one of Oblivious (`oblivious.gd`).
extends WgMoveProcedure


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if user.gender() == target.gender() or target.gender() == WgPokemon.Gender.NONE:
		return true
	return super(battle, user, target, move)
