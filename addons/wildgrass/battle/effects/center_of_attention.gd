## Follow Me and Rage Powder (feature 33, step 8) until the end of the
## turn: its holder draws to itself the move a foe aims at one Pokémon of
## its side, as the reference's; never Snipe Shot, a move of two turns,
## nor a Stalwart's or a Propeller Tail's move. Rage Powder, a powder,
## draws no Grass type's move, no Overcoat's, nor one holding Safety
## Goggles'.
extends WgBattleEffect

const _TwoTurns := preload("res://addons/wildgrass/battle/procedures/two_turns.gd")
## The moves it never draws.
const UNDRAWN: Array[StringName] = [&"snipe_shot"]
## The abilities whose moves it never draws.
const STEADY: Array[StringName] = [&"stalwart", &"propeller_tail"]

var _powder := false


func _init(origin: WgMove) -> void:
	name = &"center_of_attention"
	counter = 1
	_powder = &"powder" in origin.flags


## True if it draws `move` of `user` to its holder.
func draws(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if user.ability in STEADY or move.id in UNDRAWN:
		return false
	if battle.procedures.procedure_for(move) is _TwoTurns:
		return false
	return not (
		_powder
		and (
			(user.has_type(&"grass") and battle.rules.grass_powder_immunity)
			or user.ability == &"overcoat"
			or user.active_item(battle) == &"safety_goggles"
		)
	)
