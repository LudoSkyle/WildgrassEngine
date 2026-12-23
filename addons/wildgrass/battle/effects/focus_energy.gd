## Focus Energy (feature 33): its holder's critical stage +2 while it stays
## out, as the reference's (Dire Hit gives it, step 4; the move, step 5).
## Dragon Cheer's (`effects/dragon_cheer.gd`) is one too, of its own stages.
extends WgBattleEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")

## The critical stages it gives.
var stages := 2


func _init(_battle: WgBattle, battler: WgBattler) -> void:
	name = &"focus_energy"
	holder = battler


## `battler` takes `focus` by a move or by copying it: "{pokemon} is getting
## pumped!"; its foes' effects told, unless it copies (`on_foe_focus()`).
static func take(battle: WgBattle, battler: WgBattler, focus: WgBattleEffect) -> void:
	battler.add_effect(focus)
	battle.say("wg.battle.focused", {"pokemon": battler.name()}, battler)
	if battler.copying_rises:
		return
	for effect in _BattleField.each_effects(battle, battle.foes_of(battler), false):
		effect.on_foe_focus(battle, battler, focus)


## Passed by Baton Pass, as the reference's, its stages kept.
func on_baton_pass(battle: WgBattle, to: WgBattler) -> WgBattleEffect:
	var passed := new(battle, to)
	passed.stages = stages
	return passed


func critical_count_modifier(user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return stages if user == holder else 0
