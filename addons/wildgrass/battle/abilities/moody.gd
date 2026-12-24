## Moody (feature 33, step 6e), as the reference's: at each end of turn,
## a stat drawn among those under +6 rises by 2, then another drawn among
## those above -6 falls by 1, with their words, after its banner.
## Accuracy and evasion are drawn too, unless the `rules` config's
## `moody_accuracy` is off (the main games leave them out since generation 8).
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The stats drawn with `moody_accuracy` only.
const AIMING: Array[StringName] = [&"accuracy", &"evasion"]


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or not holder.on_field():
		return
	# Five stats or seven: one at least can rise or fall.
	var rising := _drawn(battle, 1, &"")
	var falling := _drawn(battle, -1, rising)
	show_banner(battle)
	if not rising.is_empty():
		_BattleStatuses.change_stage(battle, holder, rising, 2)
	if not falling.is_empty():
		_BattleStatuses.change_stage(battle, holder, falling, -1)


## A stat drawn among those that can go that `way`, but `other`; "" if none.
func _drawn(battle: WgBattle, way: int, other: StringName) -> StringName:
	var found: Array[StringName] = []
	for stat in WgBattler.STAGED:
		if stat in AIMING and not battle.rules.moody_accuracy:
			continue
		if stat != other and holder.stages.get(stat, 0) * way < WgBattler.MOST_STAGE:
			found.append(stat)
	if found.is_empty():
		return &""
	return found[battle.random.randi_range(0, found.size() - 1)]
