## Seed Sower and Sand Spit: another's move hitting its holder, still
## standing: its banner, then Grassy Terrain or a sandstorm for 5 turns (8
## with a Terrain Extender or a Smooth Rock held), with its words, and Sand Spit's
## animation (`sand_spit`). On already, or kept off by a primal weather:
## nothing, unsaid.
extends WgAbilityEffect

const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")
const _Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if name == &"seed_sower" and _Terrain.appliable(battle, &"grassy_terrain"):
		show_banner(battle)
		_Terrain.start(battle, &"grassy_terrain", holder)
	elif name == &"sand_spit" and _Weather.appliable(battle, &"sandstorm"):
		show_banner(battle)
		_Weather.start(battle, &"sandstorm", holder, "", true)
		_BattleAnimate.play(battle, holder, &"effects", &"sand_spit")
