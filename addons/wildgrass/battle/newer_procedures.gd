## The procedures of the moves of Generations 8 and 9 (power, damage, number
## of blows), by name, beside the others (`more_procedures.gd`), and how the
## AI weighs those striking many blows: `register()` adds them.
extends RefCounted

const _AiWeighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const _ByForm := preload("res://addons/wildgrass/battle/procedures/by_form.gd")
const _RaisedTargetStatus := preload(
	"res://addons/wildgrass/battle/procedures/raised_target_status.gd"
)

const PROCEDURES: Dictionary[StringName, GDScript] = {
	&"3hits": preload("res://addons/wildgrass/battle/procedures/three_hits.gd"),
	&"population_bomb": preload("res://addons/wildgrass/battle/procedures/population_bomb.gd"),
	&"scale_shot": preload("res://addons/wildgrass/battle/procedures/scale_shot.gd"),
	&"double_iron_bash": preload("res://addons/wildgrass/battle/procedures/double_iron_bash.gd"),
	&"water_shuriken": preload("res://addons/wildgrass/battle/procedures/water_shuriken.gd"),
	&"triple_arrows": preload("res://addons/wildgrass/battle/procedures/triple_arrows.gd"),
	&"steel_beam": preload("res://addons/wildgrass/battle/procedures/recoil.gd"),
	&"hard_press": preload("res://addons/wildgrass/battle/procedures/hard_press.gd"),
	&"grav_apple": preload("res://addons/wildgrass/battle/procedures/grav_apple.gd"),
	&"infernal_parade": preload("res://addons/wildgrass/battle/procedures/infernal_parade.gd"),
	&"bitter_malice": preload("res://addons/wildgrass/battle/procedures/basic.gd"),
	&"super_duper_effective":
	preload("res://addons/wildgrass/battle/procedures/super_duper_effective.gd"),
	&"genies_storm": preload("res://addons/wildgrass/battle/procedures/genies_storm.gd"),
	&"custom_stats_based": preload("res://addons/wildgrass/battle/procedures/psyshock.gd"),
	&"terrain_boosting": preload("res://addons/wildgrass/battle/procedures/terrain_boosting.gd"),
	&"terrain_pulse": preload("res://addons/wildgrass/battle/procedures/terrain_pulse.gd"),
	&"expanding_force": preload("res://addons/wildgrass/battle/procedures/expanding_force.gd"),
	&"rising_voltage": preload("res://addons/wildgrass/battle/procedures/rising_voltage.gd"),
	&"misty_explosion": preload("res://addons/wildgrass/battle/procedures/misty_explosion.gd"),
	&"grassy_glide": preload("res://addons/wildgrass/battle/procedures/grassy_glide.gd"),
	&"last_respects": preload("res://addons/wildgrass/battle/procedures/last_respects.gd"),
	&"lash_out": preload("res://addons/wildgrass/battle/procedures/lash_out.gd"),
	&"burning_jealousy": _RaisedTargetStatus,
	&"alluring_voice": _RaisedTargetStatus,
	&"fishious_rend": preload("res://addons/wildgrass/battle/procedures/fishious_rend.gd"),
	&"make_it_rain": preload("res://addons/wildgrass/battle/procedures/make_it_rain.gd"),
}
## The blows Population Bomb is weighed for: ten drawn at 90 accuracy each,
## 4 to 10 with the Loaded Dice, ten with Skill Link.
const POPULATION_HITS := 6.0
const POPULATION_DICE_HITS := 7.0
const POPULATION_LINK_HITS := 10.0


## Gives `battles` each procedure here, and their weighings.
static func register(battles: WgBattlesService) -> void:
	for name: StringName in PROCEDURES:
		battles.register_procedure(name, PROCEDURES[name])
	for name: StringName in [
		&"3hits", &"population_bomb", &"scale_shot", &"double_iron_bash", &"water_shuriken"
	]:
		battles.register_ai_weighing(
			name, {"weigh": _many_blows, "effectiveness": true, "power": false, "always": false}, 3
		)


## A move striking many blows: its kind, times the power of the blows it may
## land.
static func _many_blows(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	return _AiWeighing.blows_weight(battle, move, user, target, _hits(battle, move, user))


## The blows `move` of `user` is weighed for.
static func _hits(battle: WgBattle, move: WgMove, user: WgBattler) -> float:
	match move.effect:
		&"3hits":
			return 3.0
		&"double_iron_bash":
			return 2.0
		&"population_bomb":
			if user.ability == &"skill_link":
				return POPULATION_LINK_HITS
			if user.active_item(battle) == &"loaded_dice":
				return POPULATION_DICE_HITS
			return POPULATION_HITS
	var set_blows := int(_ByForm.change(battle, user, move).get("blows", 0))
	return float(set_blows) if set_blows > 0 else _AiWeighing.expected_hits(battle, user)
