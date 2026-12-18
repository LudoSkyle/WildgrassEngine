## Spikes (design 39, batch 5), on a side for the battle, as the
## reference's: a Pokémon coming in on it, grounded, loses 1/8 of its HP
## under one layer, 1/6 under two, 1/4 under three (at least 1), "… is
## hurt by the spikes!"; not with Magic Guard or Heavy-Duty Boots.
extends WgBattleEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
## Its layers at most.
const MOST := 3

## Its layers, 1 to `MOST`.
var layers := 1

## Its side: 0 the player's, 1 the foe's.
var side := 0


func _init(on_side := 0) -> void:
	name = &"spikes"
	side = on_side


func rapid_spin_affected() -> bool:
	return true


## Court Change took it across.
func on_side_swap(to: int) -> void:
	side = to


## Taken away: its words.
func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.spikes.gone" + ("" if side == 0 else ".foe"))


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	# Asked of the side's effects only as one comes in on it.
	if (
		not battle.is_grounded(with)
		or not _BattleAbilities.hurt_indirectly(with)
		or with.active_item(battle) == &"heavy_duty_boots"
	):
		return
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(with.key("wg.battle.spikes.hurt"), {"pokemon": with.name()}, with)
	]
	@warning_ignore("integer_division")
	battle.hurt(with, maxi(with.max_hp / (10 - 2 * layers), 1), &"", said)
