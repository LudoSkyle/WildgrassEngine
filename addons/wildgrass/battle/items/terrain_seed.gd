## The terrain seeds (feature 33), as the reference's: Electric and Grassy
## Seed raise their holder's Defense by 1, Misty and Psychic Seed its
## Special Defense, under their terrain: as the holder comes in with it
## on, or as it starts (`on_terrain_change`). The banner, the stage's
## words (or why it can't rise), then the seed used up.
extends WgItemEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## Seed → `[terrain, stat]`.
const SEEDS := {
	&"electric_seed": [&"electric_terrain", &"defense"],
	&"grassy_seed": [&"grassy_terrain", &"defense"],
	&"misty_seed": [&"misty_terrain", &"special_defense"],
	&"psychic_seed": [&"psychic_terrain", &"special_defense"],
}


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with == holder and battle.terrain != null and battle.terrain.name == SEEDS[name][0]:
		_use(battle)


func on_terrain_change(battle: WgBattle, terrain: StringName, _last: StringName) -> void:
	if terrain == SEEDS[name][0]:
		_use(battle)


func _use(battle: WgBattle) -> void:
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, SEEDS[name][1], 1)
	_Items.use_up(battle, holder)
