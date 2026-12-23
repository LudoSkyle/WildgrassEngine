## Powder's (design 41, batch 28), as the reference's: till the end of the
## turn, a Fire move of its holder doesn't go: its use said, "When the
## flame touched the powder on the Pokémon, it exploded!", and its holder
## loses a quarter of its max HP (at least 1), Magic Guard or heavy rain
## or not. It ends unsaid.
extends WgBattleEffect

## The part of its holder's max HP lost.
const PART := 4


func _init() -> void:
	name = &"powder"
	counter = 1


## Asked of its holder's own effects only: `user` is its holder.
func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if move.type != &"fire":
		return &""
	battle.procedures.procedure_for(move).say_used(battle, user, move)
	battle.say("wg.battle.powder.exploded", {"move": move.name})
	@warning_ignore("integer_division")
	battle.hurt(user, maxi(user.max_hp / PART, 1))
	return PREVENT
