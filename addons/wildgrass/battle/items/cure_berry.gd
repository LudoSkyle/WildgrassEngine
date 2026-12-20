## The berries curing a status (feature 33, step 6fc; held items, batch
## 2), as the reference's: Persim (confusion), Cheri (paralysis), Chesto
## (sleep), Pecha (poison, bad poison), Rawst (burn), Aspear (freeze),
## Lum (every status and confusion). As its holder, standing, is given a
## status its berry cures (the item's `statuses`, `item_rules.gd`), the
## berry is used up, then its use (the bag's rule, through the battle's
## item use: the status cured, "{pokemon} snapped out of its confusion."
## for confusion, 19:351-353). No banner. A foe with Unnerve or As One on
## the field keeps it uneaten. Lum Berry given a status with no move and
## no launcher (Toxic Orb, Toxic Spikes, Synchronize) is used up and cures
## nothing, as the reference's.
extends "res://addons/wildgrass/battle/items/berry.gd"

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _ItemRules := preload("res://addons/wildgrass/party/item_rules.gd")

## The berry curing a status given by no move for nothing, as the
## reference's.
const LUM := &"lum_berry"


func on_post_status_change(
	battle: WgBattle, status: StringName, target: WgBattler, launcher: WgBattler, move: WgMove
) -> void:
	if target == holder:
		_eaten_for(battle, status, launcher == null or move == null)


## Grown back by Harvest: eaten only if its holder has a status or
## confusion it cures, as when given one.
##
## Why: Better than the reference: its Harvest eats a Persim Berry at once,
## confused or not, a slip; the berry waits for what it cures.
func harvested(battle: WgBattle) -> void:
	var berry := _BattleBag.item_of(battle, name)
	if berry == null:
		return
	var cured := _ItemRules.statuses(berry.data)
	if holder.effect(&"confusion") != null and &"confusion" in cured:
		_eaten_for(battle, &"confusion")
	elif not holder.status.is_empty():
		_eaten_for(battle, holder.status)


## Eaten if its holder, standing and not unnerved, is given `status` and
## the berry cures it: used up, then its use, unless Lum Berry is given
## one by no move (`by_nothing`).
func _eaten_for(battle: WgBattle, status: StringName, by_nothing := false) -> void:
	if not holder.is_alive() or is_unnerved(battle):
		return
	var berry := _BattleBag.item_of(battle, name)
	if berry == null or not status in _ItemRules.statuses(berry.data):
		return
	_Items.use_up(battle, holder)
	if not by_nothing or name != LUM:
		_Items.eat(battle, holder, berry)
		return
	tell_eaten(battle, berry)
