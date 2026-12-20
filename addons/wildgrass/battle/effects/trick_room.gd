## Trick Room (design 41, batch 25), as the reference's: on the field for
## `TURNS` turns, counted at the end of each; among moves of the same
## priority, the slower goes first (`action()` of `battle_order.gd`), a
## tie still drawn. Switches and the rest keep their order. As it ends,
## or once used again, "The twisted dimensions returned to normal!"
## (18:122).
extends WgBattleEffect

## Its turns.
const TURNS := 5


func _init() -> void:
	name = &"trick_room"
	counter = TURNS


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.trick_room.ended")
