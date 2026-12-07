## Shed Skin and Hydration (feature 33, step 6c), as the reference's: at
## the end of turn, a holder with a status: its banner, then the status
## cured with its words. Shed Skin, 34 times in 100 (drawn on
## `battle.random` only with a status; the main games' 1/3); Hydration, in
## the rain felt.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## Shed Skin's draw: it acts when the number drawn is this or more.
const KEPT_BELOW := 0.66


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or holder.status.is_empty():
		return
	if name == &"hydration":
		if _BattleAbilities.weather_of(self) != &"rain":
			return
	elif battle.random.randf() < KEPT_BELOW:
		return
	show_banner(battle)
	battle.cure(holder, true)
