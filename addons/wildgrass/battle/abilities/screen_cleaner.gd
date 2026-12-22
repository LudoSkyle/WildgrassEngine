## Screen Cleaner: as its holder comes in, Reflect, Light Screen and Aurora
## Veil end on both sides, the foes' first, its banner before their words;
## nothing, unsaid, with none.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

const WALLS: Array[StringName] = [&"reflect", &"light_screen", &"aurora_veil"]


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	var shown := false
	var sides: Array[int] = [1 - holder.side, holder.side]
	for side in sides:
		for wall: WgBattleEffect in battle.side_effects[side].duplicate():
			if wall.name not in WALLS or wall.is_dead():
				continue
			if not shown:
				show_banner(battle)
				shown = true
			_BattleStatuses.remove_effect(battle, battle.side_effects[side], wall)
