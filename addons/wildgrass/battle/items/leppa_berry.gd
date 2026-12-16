## Leppa Berry (design 39, batch 4), as the reference's: at the end of a
## turn, a holder with a move at 0 PP eats it: the move
## `battle_items.gd`'s `berry_move()` picks gets back its PP, "{pokemon}
## restored PP to its {move} move using {item}!" (19:917), then the berry
## is used up. No banner.
extends WgItemEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")


func on_end_turn_event(battle: WgBattle) -> void:
	if not _out_of_pp():
		return
	var berry := _BattleBag.item_of(battle, name)
	if berry == null:
		return
	_Items.eat(battle, holder, berry)
	_Items.use_up(battle, holder)


## True if one of the holder's moves is at 0 PP.
func _out_of_pp() -> bool:
	for slot in holder.moves:
		if slot.pp == 0:
			return true
	return false
