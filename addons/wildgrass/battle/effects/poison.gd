## Poison (feature 33): max HP / 8 at each end of turn (the config's
## `poison_fraction`).
extends "res://addons/wildgrass/battle/effects/status_base.gd"

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")
const _PoisonHeal := preload("res://addons/wildgrass/battle/abilities/poison_heal.gd")

var _fraction := 8


func _init(battle: WgBattle, battler: WgBattler) -> void:
	super(battle, battler)
	name = &"poison"
	already = "wg.battle.already.poison"
	same = [&"poison", &"toxic"]
	_fraction = battle.config.poison_fraction


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or not _BattleAbilities.hurt_indirectly(holder):
		return
	if _PoisonHeal.soothes(battle, holder):
		return
	battle.say("wg.battle.hurt_by_poison", {"pokemon": holder.name()}, holder)
	_BattleAnimate.play(battle, holder, &"statuses", &"poison")
	battle.hurt(holder, _part(_fraction))
