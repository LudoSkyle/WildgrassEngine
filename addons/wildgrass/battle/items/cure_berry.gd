## Persim Berry (feature 33, step 6fc), as the reference's: as the holder,
## standing, is given a status its berry cures (confusion), the berry is
## used up, then its use (the bag's rule, `item_rules.gd`, through the
## battle's item use: "{pokemon} snapped out of its confusion.",
## 19:351-353). No banner.
extends WgItemEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _ItemRules := preload("res://addons/wildgrass/party/item_rules.gd")


func on_post_status_change(
	battle: WgBattle, status: StringName, target: WgBattler, _launcher: WgBattler, _move: WgMove
) -> void:
	if target != holder or not holder.is_alive():
		return
	var berry := _BattleBag.item_of(battle, name)
	if berry == null or not status in _ItemRules.statuses(berry.data):
		return
	_Items.use_up(battle, holder)
	_Items.eat(battle, holder, berry)
