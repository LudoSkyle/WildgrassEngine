## Covert Cloak, as the reference's: a damaging move's added effect from
## another, any status (confusion and a flinch too) or a stat lowered,
## keeps off the holder: the item's banner, no words. A status move's, its
## own moves' and what no move does go through. The moves whose own effect
## it stops ask `keeps_off()`.
extends WgItemEffect


## True if `target` wears a working Covert Cloak that keeps the added
## effect of `move` of `user` off it, its banner then shown: for the moves
## whose effect is neither a status nor a stat (Psychic Noise, Anchor
## Shot).
static func keeps_off(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if target == user or move.category == WgMove.Category.STATUS:
		return false
	if target.active_item(battle) != &"covert_cloak":
		return false
	var event := WgBattleEvent.of(&"item", target)
	event.what = &"covert_cloak"
	battle.events.append(event)
	return true


func on_status_prevention(
	battle: WgBattle, target: WgBattler, _status: StringName, launcher: WgBattler, move: WgMove
) -> StringName:
	return _kept(battle, target, launcher, move)


func on_stat_decrease_prevention(
	battle: WgBattle,
	target: WgBattler,
	_stat: StringName,
	_stages: int,
	launcher: WgBattler,
	move: WgMove
) -> StringName:
	return _kept(battle, target, launcher, move)


func _kept(battle: WgBattle, target: WgBattler, launcher: WgBattler, move: WgMove) -> StringName:
	if target != holder or launcher == null or launcher == holder:
		return &""
	if move == null or move.category == WgMove.Category.STATUS:
		return &""
	show_banner(battle)
	return PREVENT
