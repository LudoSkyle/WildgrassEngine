## Electric Gem (feature 33, step 6f): the holder's first damaging move of
## the gem's type (as played) whose damage is dealt: the item's banner,
## × 1.3 (`mod3_multiplier`, the damage's last), the gem used up before
## the HP fall (`use_up()` of `battle_items.gd`). A miss, an immunity, a
## status move: nothing shown, the gem kept; the reference shows its
## banner there.
extends WgItemEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## Each gem's type.
const TYPES: Dictionary[StringName, StringName] = {
	&"electric_gem": &"electric",
}
## The damage, times this.
const FACTOR := 1.3


func mod3_multiplier(
	user: WgBattler, _target: WgBattler, move: WgMove, _effectiveness: float
) -> float:
	if user != holder or TYPES.get(name) != move.type:
		return 1.0
	show_banner(current_battle)
	_Items.use_up(current_battle, holder)
	return FACTOR
