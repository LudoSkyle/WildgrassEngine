## `electro_ball` (design 41, batch 3): its power by how many times faster
## its user is than its target (their Speed with stages and effects): 4
## times or more 150, 3 times 120, 2 times 80, as fast 60, slower 40.
##
## Why: Better than the reference: the main games put exactly 4, 3, 2
## times or as fast in the higher band, as two of the three wikis state
## and none contradicts; the reference's strict bounds put them one band
## lower.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## Each band: the times faster at least, its power; slower, `SLOWER`.
const BANDS: Array[Array] = [[4.0, 150], [3.0, 120], [2.0, 80], [1.0, 60]]
const SLOWER := 40


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, _move: WgMove) -> int:
	var times := (
		float(_BattleFormulas.stat_of(battle, user, &"speed"))
		/ _BattleFormulas.stat_of(battle, target, &"speed")
	)
	for band: Array in BANDS:
		if times >= band[0]:
			return band[1]
	return SLOWER
