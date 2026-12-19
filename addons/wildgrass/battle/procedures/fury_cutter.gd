## `fury_cutter` (design 41, batch 6), as the reference's: its power doubles
## with each success in a row before it (`effects/fury_cutter.gd`), 160 at
## most. The row starts again as its blow is dealt if it was broken, and
## grows on a success, a blow its doll took aside.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _FuryCutter := preload("res://addons/wildgrass/battle/effects/fury_cutter.gd")
## Its highest power.
const MOST := 160


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var row := user.effect(&"fury_cutter") as _FuryCutter
	var doublings := row.row(battle) if row != null else 0
	return int(minf(super(battle, user, target, move) * pow(2.0, doublings), MOST))


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var row := user.effect(&"fury_cutter") as _FuryCutter
	if row != null:
		row.uses = row.row(battle)
	return super(battle, user, move, targets)


func deal_effect(
	_battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var row := user.effect(&"fury_cutter") as _FuryCutter
	if row == null:
		row = _FuryCutter.new(move.id)
		user.add_effect(row)
	row.uses += 1
	return true
