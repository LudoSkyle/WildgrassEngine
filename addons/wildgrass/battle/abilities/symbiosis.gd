## Symbiosis (design 41, batch 41), as the reference's: it reaches its
## holder's allies (`reaches_allies()`). An ally left holding nothing
## (an item used up, flung, eaten), the holder gives it its own: its
## banner, "{pokemon} shared its {item} with {ally}!" (19:1219), then the
## item changes hands. Not after Knock Off, Thief or Incinerate (the
## reference's burnt item), nor to an ally about to switch out
## (`switch_requests`: Eject Button), nor an item the holder can't lose
## (`can_lose()`). Each keeps after the battle what it then holds, as the
## reference's. Flung, thrown by Natural Gift, or while the holder holds
## a gem, it is given once the move's blow landed (`on_post_damage`).
extends WgAbilityEffect

const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")

## The moves after whose blow it gives.
const DEFERRED_MOVES: Array[StringName] = [&"fling", &"natural_gift"]
## The moves after which it gives nothing (by their effect).
const REFUSED_EFFECTS: Array[StringName] = [&"knock_off", &"thief", &"incinerate"]

## The ally given its item once the move's blow landed; none: no gift
## waiting.
var waiting: WgBattler = null


func reaches_allies() -> bool:
	return true


func on_post_item_change(
	battle: WgBattle, battler: WgBattler, _item: StringName, _launcher: WgBattler, move: WgMove
) -> void:
	if battler == holder:
		return
	waiting = null
	if String(holder.held_item).contains("_gem") or (move != null and move.id in DEFERRED_MOVES):
		waiting = battler
		return
	_give(battle, battler, move)


func on_post_damage(
	battle: WgBattle, _target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if waiting == null or launcher == null or move == null:
		return
	var ally := waiting
	waiting = null
	_give(battle, ally, move)


func _give(battle: WgBattle, ally: WgBattler, move: WgMove) -> void:
	if not ally in battle.allies_of(holder) or not ally.held_item.is_empty():
		return
	if move != null and move.effect in REFUSED_EFFECTS:
		return
	for request: Dictionary in battle.switch_requests:
		if request.get("who") == ally:
			return
	if (
		not _BattleItems.can_lose(battle, holder, holder)
		or not _BattleItems.can_receive(battle, ally, holder.held_item)
	):
		return
	var item := holder.held_item
	var found := _BattleBag.item_of(battle, item)
	show_banner(battle)
	battle.say(
		"wg.battle.symbiosis",
		{
			"pokemon": holder.name(),
			"item": found.name if found != null else String(item),
			"ally": ally.name()
		},
		holder
	)
	_BattleItems.change_item(battle, holder, &"", null, null)
	_BattleItems.change_item(battle, ally, item, holder, null)
	holder.kept_item = &""
	ally.kept_item = item
