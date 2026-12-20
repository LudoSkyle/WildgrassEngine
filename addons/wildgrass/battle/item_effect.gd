## A held item in battle (feature 33, step 6): the effect of its battler's
## item, made by the battle when first asked and made again when the item
## changes. It never counts down. `name` is the item.
class_name WgItemEffect
extends WgBattleEffect


## Shows its banner: its battler's name and the item's, as the reference's
## `show_item`; the screen doesn't wait for it.
func show_banner(battle: WgBattle) -> void:
	var event := WgBattleEvent.of(&"item", holder)
	event.what = name
	battle.events.append(event)


## Eaten whole by its holder another way than its own (Pluck, Bug Bite):
## the berry's own rule on its holder, true if it has one; else the
## item's use acts (`eat()` of `battle_items.gd`).
func eaten_by_force(_battle: WgBattle) -> bool:
	return false


## Its holder has just got it back by Harvest (design 41, batch 41): the
## berry's own check, as the reference's `execute_berry_effect` (a
## healing berry eaten if its holder is low enough); nothing by default.
func harvested(_battle: WgBattle) -> void:
	pass


## Thrown at its holder by Fling (design 41, batch 13), as the reference's
## `apply_common_effects_with_fling`: what it does to it (White Herb,
## Mental Herb); nothing by default.
func on_flung(_battle: WgBattle) -> void:
	pass
