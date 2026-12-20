## Electric Surge, Grassy Surge, Misty Surge and Psychic Surge (design 41,
## batch 34), as the reference's: as its holder comes in, its banner, then
## its terrain for 5 turns (8 with a Terrain Extender held), in place of
## the one on (`effects/terrain.gd`'s `start()`). Its terrain on already:
## nothing, unsaid.
extends WgAbilityEffect

const _Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")

## The terrain each ability brings.
const TERRAINS: Dictionary[StringName, StringName] = {
	&"electric_surge": &"electric_terrain",
	&"grassy_surge": &"grassy_terrain",
	&"misty_surge": &"misty_terrain",
	&"psychic_surge": &"psychic_terrain",
}


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	var terrain: StringName = TERRAINS.get(name, &"")
	if with != holder or not _Terrain.appliable(battle, terrain):
		return
	show_banner(battle)
	_Terrain.start(battle, terrain, holder)
