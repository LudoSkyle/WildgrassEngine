## Sticky Web (design 39, batch 5), on a side for the battle, as the
## reference's: a grounded Pokémon coming in on it, "… was caught in a
## sticky web!", then its Speed -1, lowered by no one (Clear Body keeps it
## off, Defiant answers it); not with Heavy-Duty Boots.
extends WgBattleEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## Its side: 0 the player's, 1 the foe's.
var side := 0


func _init(on_side := 0) -> void:
	name = &"sticky_web"
	side = on_side


func rapid_spin_affected() -> bool:
	return true


## Court Change took it across.
func on_side_swap(to: int) -> void:
	side = to


## Taken away: its words.
func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.sticky_web.gone" + ("" if side == 0 else ".foe"))


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	# Asked of the side's effects only as one comes in on it.
	if not battle.is_grounded(with) or with.active_item(battle) == &"heavy_duty_boots":
		return
	battle.say("wg.battle.sticky_web.caught", {"pokemon": with.name()}, with)
	_BattleStatuses.change_stage(battle, with, &"speed", -1)
