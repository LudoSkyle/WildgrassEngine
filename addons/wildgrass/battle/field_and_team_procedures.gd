## The procedures of the attacks of Generations VII to IX on the field, the
## team, the stats and the items (spec MOV-420 on), by name.
## `more_procedures.gd` has them registered, with how the AI weighs them.
extends RefCounted

const _AiWeighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const _WallBlow := preload("res://addons/wildgrass/battle/procedures/wall_blow.gd")
const _HazardBlow := preload("res://addons/wildgrass/battle/procedures/hazard_blow.gd")
const _IceSpinner := preload("res://addons/wildgrass/battle/procedures/ice_spinner.gd")

const PROCEDURES: Dictionary[StringName, GDScript] = {
	&"glitzy_glow": _WallBlow,
	&"baddy_bad": _WallBlow,
	&"stone_axe": _HazardBlow,
	&"ceaseless_edge": _HazardBlow,
	&"freezy_frost": preload("res://addons/wildgrass/battle/procedures/freezy_frost.gd"),
	&"sappy_seed": preload("res://addons/wildgrass/battle/procedures/sappy_seed.gd"),
	&"sparkly_swirl": preload("res://addons/wildgrass/battle/procedures/sparkly_swirl.gd"),
	&"ice_spinner": _IceSpinner,
	&"steel_roller": _IceSpinner,
	&"eerie_spell": preload("res://addons/wildgrass/battle/procedures/eerie_spell.gd"),
	&"upper_hand": preload("res://addons/wildgrass/battle/procedures/upper_hand.gd"),
	&"clear_smog": preload("res://addons/wildgrass/battle/procedures/haze.gd"),
	&"do_nothing": preload("res://addons/wildgrass/battle/procedures/do_nothing.gd"),
}


## Gives `battles` each procedure here, and the AI's weighings of them.
static func register(battles: WgBattlesService) -> void:
	for name: StringName in PROCEDURES:
		battles.register_procedure(name, PROCEDURES[name])
	battles.register_ai_weighing(
		&"steel_roller",
		{"weigh": _while_usable, "effectiveness": true, "power": true, "always": false},
		3
	)


## The kind's weight while the move would work (`usable()` of its
## procedure), else low, as Last Resort's.
static func _while_usable(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	if battle.procedures.procedure_for(move).usable(battle, user, move):
		return _AiWeighing.kind_weight(battle, move, user, target)
	return _AiWeighing.low_odd(battle)
