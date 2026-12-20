## Toxic (feature 33): max HP × n / 16 at each end of turn, n one more each
## time; n starts again when it leaves the field.
extends "res://addons/wildgrass/battle/effects/status_base.gd"

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")
const _PoisonHeal := preload("res://addons/wildgrass/battle/abilities/poison_heal.gd")

var count := 0
var _fraction := 16


func _init(battle: WgBattle, battler: WgBattler) -> void:
	super(battle, battler)
	name = &"toxic"
	already = "wg.battle.already.poison"
	same = [&"poison", &"toxic"]
	_fraction = battle.config.toxic_fraction


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive():
		return
	count += 1
	# Magic Guard: its count still grows (step 6e''b).
	if not _BattleAbilities.hurt_indirectly(holder):
		return
	if _PoisonHeal.soothes(battle, holder):
		return
	battle.say("wg.battle.hurt_by_poison", {"pokemon": holder.name()}, holder)
	_BattleAnimate.play(battle, holder, &"statuses", &"toxic")
	battle.hurt(holder, _part(_fraction, count))


func reset() -> void:
	count = 0
