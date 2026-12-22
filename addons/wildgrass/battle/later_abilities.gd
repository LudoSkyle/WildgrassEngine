## The abilities of the later games (Generations VIII and IX), registered with
## the battles service after those of `own_effects.gd`.
extends RefCounted

const _TypeBoost := preload("res://addons/wildgrass/battle/abilities/type_boost.gd")
const _PowerFactor := preload("res://addons/wildgrass/battle/abilities/power_factor.gd")
const _AllyPower := preload("res://addons/wildgrass/battle/abilities/ally_power.gd")

## The abilities' effects (`WgAbilityEffect`), by ability.
const ABILITIES: Dictionary[StringName, GDScript] = {
	&"dragon_s_maw": _TypeBoost,
	&"rocky_payload": _TypeBoost,
	&"transistor": _TypeBoost,
	&"sharpness": _PowerFactor,
	&"punk_rock": _PowerFactor,
	&"ice_scales": _PowerFactor,
	&"power_spot": _AllyPower,
	&"steely_spirit": _AllyPower,
	&"earth_eater": preload("res://addons/wildgrass/battle/abilities/type_absorb.gd"),
	&"well_baked_body": preload("res://addons/wildgrass/battle/abilities/sap_sipper.gd"),
	&"libero": preload("res://addons/wildgrass/battle/abilities/protean.gd"),
	&"mind_s_eye": preload("res://addons/wildgrass/battle/abilities/keen_eye.gd"),
	&"lingering_aroma": preload("res://addons/wildgrass/battle/abilities/mummy.gd"),
	&"gorilla_tactics": preload("res://addons/wildgrass/battle/abilities/gorilla_tactics.gd"),
	&"armor_tail": preload("res://addons/wildgrass/battle/abilities/armor_tail.gd"),
}


static func register(battles: WgBattlesService) -> void:
	for symbol: StringName in ABILITIES:
		battles.register_effect(&"ability", symbol, ABILITIES[symbol])
