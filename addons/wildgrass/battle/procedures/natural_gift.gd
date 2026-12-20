## `natural_gift` (design 41, batch 8): `basic`, of the type and power of
## its user's held berry (its `natural_gift_type` and
## `natural_gift_power`), as the reference's; "But it failed!" holding no
## berry. The item held is read, so Klutz, Embargo and Magic Room don't
## stop it, as the reference's. Its blow uses the berry up, not a miss.
## The move played is a copy of it with that type and power
## (`played_move()`), which no effect changes (`type_kept`): striking twice
## (Parental Bond), the berry is used up at the first blow, the second as
## strong.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
## The mark of the move played, its power its berry's.
const GIFTED := &"wg_gifted"


func _init() -> void:
	type_kept = true


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return holds_berry(battle, user) and super(battle, user, move)


func played_move(battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	var played := move.duplicate() as WgMove
	played.type = StringName(str(berry_of(battle, user).get("natural_gift_type", move.type)))
	played.power = power_of(battle, user, null, move)
	played.set_meta(GIFTED, true)
	return played


func power_of(battle: WgBattle, user: WgBattler, _target: WgBattler, move: WgMove) -> int:
	if move.has_meta(GIFTED):
		return move.power
	return int(berry_of(battle, user).get("natural_gift_power", move.power))


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	super(battle, user, move, targets)
	if struck == 0:
		_BattleItems.use_up(battle, user)
	return true


## True if `user` holds a berry (an item whose data has a `berry`).
static func holds_berry(battle: WgBattle, user: WgBattler) -> bool:
	var item := _BattleBag.item_of(battle, user.held_item)
	return item != null and item.data.has("berry")


## The data of the berry `user` holds; {} if none.
static func berry_of(battle: WgBattle, user: WgBattler) -> Dictionary:
	return (
		_BattleBag.item_of(battle, user.held_item).data["berry"]
		if holds_berry(battle, user)
		else {}
	)
