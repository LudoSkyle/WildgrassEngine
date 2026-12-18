## Stealth Rock (design 39, batch 5), on a side for the battle, as the
## reference's: a Pokémon coming in on it, on the ground or not, loses 1/8
## of its HP times how hard Rock hits it (1/32 to 1/2), at least 1;
## "Pointed stones dug into …!" after its HP. Not with Magic Guard or
## Heavy-Duty Boots.
extends WgBattleEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

## The type of its stones.
const TYPE := &"rock"

## Its side: 0 the player's, 1 the foe's.
var side := 0


func _init(on_side := 0) -> void:
	name = &"stealth_rock"
	side = on_side


func rapid_spin_affected() -> bool:
	return true


## Court Change took it across.
func on_side_swap(to: int) -> void:
	side = to


## Taken away: its words.
func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.stealth_rock.gone" + ("" if side == 0 else ".foe"))


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	# Asked of the side's effects only as one comes in on it.
	if (
		not _BattleAbilities.hurt_indirectly(with)
		or with.active_item(battle) == &"heavy_duty_boots"
	):
		return
	var factor := _BattleFormulas.type_factor(battle, TYPE, with)
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(
			with.key("wg.battle.stealth_rock.hurt"), {"pokemon": with.name()}, with
		)
	]
	battle.hurt(with, maxi(floori(with.max_hp * factor / 8.0), 1), &"", said)
