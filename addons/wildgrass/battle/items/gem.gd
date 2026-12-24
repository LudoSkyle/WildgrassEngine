## The 18 gems (feature 33, step 6f), Fire Gem to Fairy Gem: the holder's first
## damaging move of the gem's type (as played; the type its name starts with)
## whose damage is dealt: the item's banner, × 1.3 (the `rules` config's
## `gem_factor`; `mod3_multiplier`, the damage's last), the gem used up before
## the HP fall (`use_up()` of `battle_items.gd`). A miss, an immunity, a status
## move: nothing shown, the gem kept; the reference shows its banner there. A
## pledge keeps it, as the reference's; a one-hit KO never counts its damage, a
## typeless move matches no gem.
extends WgItemEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## The moves that keep the gem, by their procedure.
const KEPT_BY: Array[StringName] = [&"pledge"]


func mod3_multiplier(
	user: WgBattler, _target: WgBattler, move: WgMove, _effectiveness: float
) -> float:
	if user != holder or move.effect in KEPT_BY or gem_type() != move.type:
		return 1.0
	show_banner(current_battle)
	_Items.use_up(current_battle, holder)
	return current_battle.rules.gem_factor


## The gem's type: its name without "_gem" (Acrobatics reads it).
func gem_type() -> StringName:
	return StringName(String(name).trim_suffix("_gem"))
