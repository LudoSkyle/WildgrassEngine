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

## Its side: 0 the player's, 1 the foe's.
var side := 0


func _init(on_side := 0) -> void:
	name = &"toxic_spikes"
	side = on_side


## True if `on_side` has as many layers as it can.
static func full(battle: WgBattle, on_side: int) -> bool:
	var spikes := _BattleStatuses.side_effect(battle, on_side, &"toxic_spikes")
	return spikes != null and int(spikes.get(&"layers")) >= MOST


## A layer more on `on_side`, not full, with its words.
static func lay(battle: WgBattle, on_side: int) -> void:
	var spikes := _BattleStatuses.side_effect(battle, on_side, &"toxic_spikes")
	if spikes == null:
		_BattleStatuses.add_side_effect(battle, on_side, new(on_side))
	else:
		spikes.set(&"layers", int(spikes.get(&"layers")) + 1)
	battle.say("wg.battle.toxic_spikes" + ("" if on_side == 0 else ".foe"))


func rapid_spin_affected() -> bool:
	return true


## Court Change took it across.
func on_side_swap(to: int) -> void:
	side = to


## Taken away: its words.
func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.toxic_spikes.gone" + ("" if side == 0 else ".foe"))


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	# Asked of the side's effects only as one comes in on it.
	if not battle.is_grounded(with):
		return
	if with.has_type(&"poison"):
		_BattleStatuses.remove_effect(battle, battle.side_effects[with.side], self)
		return
	if with.has_type(&"steel") or with.active_item(battle) == &"heavy_duty_boots":
		return
	_BattleStatuses.give_status(battle, with, &"poison" if layers == 1 else &"toxic")
