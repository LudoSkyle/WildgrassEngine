## `secret_power` (design 41, batch 12): Secret Power, as the reference's:
## `basic`, then its effect by the battle's place (`current_place()` of
## `WgBattle`: the terrain first), the `battle` config's
## `secret_power_effects`: a status (`status`) or a stage (`stat`,
## `stages`) on each target, drawn once for all at `CHANCE` %. A place with
## no effect keeps every target off, unsaid (after their immunity's words
## and the move's accuracy).
##
## Why: Better than the reference: 30 %, as the main games (the reference
## draws 31 %: `rand(100) > 30` leaves the effect out).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## The effect's chance, in percent.
const CHANCE := 30.0


func _init() -> void:
	sure_effect = true


func reach(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> StringName:
	var why := super(battle, user, target, move)
	if not battle.config.secret_power_effects.has(_place(battle)):
		return &"blocked"
	return why


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if not _BattleFormulas.chance(battle, CHANCE):
		return true
	var effect: Dictionary = battle.config.secret_power_effects[_place(battle)]
	for target in targets:
		if effect.has("status"):
			_BattleStatuses.give_status(
				battle, target, StringName(str(effect["status"])), user, move
			)
		else:
			var stat := StringName(str(effect.get("stat", "")))
			_BattleStatuses.change_stage(
				battle, target, stat, int(effect.get("stages", 0)), user, move
			)
	return true


static func _place(battle: WgBattle) -> String:
	return String(battle.current_place())
