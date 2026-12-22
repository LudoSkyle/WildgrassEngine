## `freezy_frost` (spec MOV-422): `basic`, then every Pokémon on the
## field loses its stages, each said (`haze.gd`), as the reference's;
## nothing more when a doll took the blow.
extends "res://addons/wildgrass/battle/procedures/haze.gd"


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return super(battle, user, move, battle.fighting())
