## Baton Pass's mark on its user (design 39), as the reference's: as it
## leaves, the one coming in takes its stages, its confusion and the
## effects that pass (`taken()`, then `given()`).
extends WgBattleEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func _init() -> void:
	name = &"baton_pass"


## What `who`, leaving by Baton Pass (its mark `baton_pass`), passes on,
## taken before it is recalled: its stages, its confusion, its effects
## still on. {} if not by Baton Pass.
static func taken(who: WgBattler) -> Dictionary:
	if who.effect(&"baton_pass") == null:
		return {}
	var kept: Array[WgBattleEffect] = []
	for effect in who.effects:
		if not effect.is_dead():
			kept.append(effect)
	return {
		"stages": who.stages.duplicate(),
		"confused": who.effect(&"confusion") != null,
		"effects": kept,
	}


## `with`, come in by Baton Pass, takes `passing` (`taken()`), as the
## reference's: the stages, confusion again (its words), then each
## effect's `on_baton_pass()`.
static func given(battle: WgBattle, passing: Dictionary, with: WgBattler) -> void:
	if passing.is_empty():
		return
	var stages: Dictionary = passing["stages"]
	for stat in WgBattler.STAGED:
		with.stages[stat] = stages.get(stat, 0)
	if passing["confused"]:
		_BattleStatuses.give_status(battle, with, &"confusion")
	for effect: WgBattleEffect in passing["effects"]:
		var passed := effect.on_baton_pass(battle, with)
		if passed != null:
			with.add_effect(passed)
