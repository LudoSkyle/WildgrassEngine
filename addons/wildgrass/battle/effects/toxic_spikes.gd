## Toxic Spikes (design 39, batch 5), on a side for the battle, as the
## reference's: a grounded Pokémon coming in on it is poisoned under one
## layer, badly poisoned under two, as any status given (its refusal's
## words, Immunity's); not a Steel type, nor with Heavy-Duty Boots. A
## grounded Poison type takes them away, its boots or not: "The poison
## spikes disappeared from around your team's feet!".
extends WgBattleEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
## Its layers at most.
const MOST := 2

## Its layers, 1 to `MOST`.
var layers := 1


func _init() -> void:
	name = &"toxic_spikes"


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	# Asked of the side's effects only as one comes in on it.
	if not battle.is_grounded(with):
		return
	if with.has_type(&"poison"):
		kill()
		battle.say("wg.battle.toxic_spikes.gone" + ("" if with.side == 0 else ".foe"))
		return
	if with.has_type(&"steel") or with.held_item == &"heavy_duty_boots":
		return
	_BattleStatuses.give_status(battle, with, &"poison" if layers == 1 else &"toxic")
