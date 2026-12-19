## `magnitude` (design 41, batch 7): `basic`, its magnitude drawn once a
## use after "used" (`MAGNITUDES`), "Magnitude {n}!" said, its power the
## magnitude's on every target (the reference gives a second target 70);
## 70 to the AI, before any draw, as the reference's. Twice the damage on
## a Pokémon underground (the `battle` config's `out_of_reach_doubled`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## Each magnitude: `[the draw of 0 to 99 it stays under, its magnitude,
## its power]`, as the reference's.
const MAGNITUDES: Array[Array] = [
	[5, 4, 10], [15, 5, 30], [35, 6, 50], [65, 7, 70], [85, 8, 90], [95, 9, 110], [100, 10, 150]
]
## Its power before a draw (the AI's).
const UNDRAWN_POWER := 70
## The meta a drawn copy of the move carries.
const DRAWN := &"wg_drawn"


func played_move(battle: WgBattle, _user: WgBattler, move: WgMove) -> WgMove:
	var row := magnitude_for(battle.random.randi_range(0, 99))
	battle.say("wg.battle.magnitude." + str(row[1]))
	var played := move.duplicate() as WgMove
	played.power = row[2]
	played.set_meta(DRAWN, true)
	return played


func power_of(_battle: WgBattle, _user: WgBattler, _target: WgBattler, move: WgMove) -> int:
	return move.power if move.has_meta(DRAWN) else UNDRAWN_POWER


## The row of `MAGNITUDES` a draw `dice` of 0 to 99 gives: the first it
## stays under, the last for any draw left.
static func magnitude_for(dice: int) -> Array:
	for row: Array in MAGNITUDES.slice(0, MAGNITUDES.size() - 1):
		if row[0] > dice:
			return row
	return MAGNITUDES.back()
