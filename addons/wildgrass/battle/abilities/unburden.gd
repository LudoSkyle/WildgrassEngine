## Unburden (feature 33, step 6e'''a): once the holder's own item is taken
## or used up (`change_item()` of `battle_items.gd` leaving it nothing),
## its banner, then its Speed × 2, read by the turn's order; given an item
## again, or leaving the field, no more. The reference also boosts the
## holder when it takes another's item away, and keeps an item used up
## boosting after it came back.
extends WgAbilityEffect

## True while the boost holds.
var boosted := false


func on_post_item_change(
	battle: WgBattle, target: WgBattler, item: StringName, _launcher: WgBattler, _move: WgMove
) -> void:
	if target != holder:
		return
	boosted = item.is_empty()
	if boosted:
		show_banner(battle)


func stat_modifier(stat: StringName) -> float:
	return 2.0 if boosted and stat == &"speed" else 1.0


func on_switch_event(_battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == holder and with != holder:
		boosted = false
