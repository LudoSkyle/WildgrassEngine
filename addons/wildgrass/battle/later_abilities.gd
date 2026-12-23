## The abilities of the later games (Generations VIII and IX), registered with
## the battles service after those of `own_effects.gd`.
extends RefCounted

const _TypeBoost := preload("res://addons/wildgrass/battle/abilities/type_boost.gd")
const _PowerFactor := preload("res://addons/wildgrass/battle/abilities/power_factor.gd")
const _AllyPower := preload("res://addons/wildgrass/battle/abilities/ally_power.gd")
const _Ruin := preload("res://addons/wildgrass/battle/abilities/ruin.gd")
const _EntryStage := preload("res://addons/wildgrass/battle/abilities/entry_stage.gd")
const _EntryHelp := preload("res://addons/wildgrass/battle/abilities/entry_help.gd")
const _Frenzy := preload("res://addons/wildgrass/battle/abilities/frenzy.gd")
const _ChargedUp := preload("res://addons/wildgrass/battle/abilities/charged_up.gd")
const _Paradox := preload("res://addons/wildgrass/battle/abilities/paradox.gd")
const _BlowField := preload("res://addons/wildgrass/battle/abilities/blow_field.gd")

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
	&"tablets_of_ruin": _Ruin,
	&"sword_of_ruin": _Ruin,
	&"vessel_of_ruin": _Ruin,
	&"beads_of_ruin": _Ruin,
	&"intrepid_sword": _EntryStage,
	&"dauntless_shield": _EntryStage,
	&"supersweet_syrup": _EntryStage,
	&"hospitality": _EntryHelp,
	&"curious_medicine": _EntryHelp,
	&"costar": _EntryHelp,
	&"screen_cleaner": preload("res://addons/wildgrass/battle/abilities/screen_cleaner.gd"),
	&"supreme_overlord": preload("res://addons/wildgrass/battle/abilities/supreme_overlord.gd"),
	&"pastel_veil": preload("res://addons/wildgrass/battle/abilities/pastel_veil.gd"),
	&"orichalcum_pulse": _Frenzy,
	&"hadron_engine": _Frenzy,
	&"electromorphosis": _ChargedUp,
	&"wind_power": _ChargedUp,
	&"seed_sower": _BlowField,
	&"sand_spit": _BlowField,
	&"anger_shell": preload("res://addons/wildgrass/battle/abilities/berserk.gd"),
	&"steam_engine": preload("res://addons/wildgrass/battle/abilities/justified.gd"),
	&"toxic_chain": preload("res://addons/wildgrass/battle/abilities/poison_touch.gd"),
	&"cotton_down": preload("res://addons/wildgrass/battle/abilities/cotton_down.gd"),
	&"wind_rider": preload("res://addons/wildgrass/battle/abilities/wind_rider.gd"),
	&"thermal_exchange": preload("res://addons/wildgrass/battle/abilities/thermal_exchange.gd"),
	&"toxic_debris": preload("res://addons/wildgrass/battle/abilities/toxic_debris.gd"),
	&"wandering_spirit": preload("res://addons/wildgrass/battle/abilities/wandering_spirit.gd"),
	&"perish_body": preload("res://addons/wildgrass/battle/abilities/perish_body.gd"),
	&"mirror_armor": preload("res://addons/wildgrass/battle/abilities/mirror_armor.gd"),
	&"ball_fetch": preload("res://addons/wildgrass/battle/abilities/ball_fetch.gd"),
	&"cud_chew": preload("res://addons/wildgrass/battle/abilities/cud_chew.gd"),
	&"good_as_gold": preload("res://addons/wildgrass/battle/abilities/good_as_gold.gd"),
	&"purifying_salt": preload("res://addons/wildgrass/battle/abilities/purifying_salt.gd"),
	&"mimicry": preload("res://addons/wildgrass/battle/abilities/mimicry.gd"),
	&"hunger_switch": preload("res://addons/wildgrass/battle/abilities/hunger_switch.gd"),
	&"ice_face": preload("res://addons/wildgrass/battle/abilities/ice_face.gd"),
	&"gulp_missile": preload("res://addons/wildgrass/battle/abilities/gulp_missile.gd"),
	&"zero_to_hero": preload("res://addons/wildgrass/battle/abilities/zero_to_hero.gd"),
	&"neutralizing_gas": preload("res://addons/wildgrass/battle/abilities/neutralizing_gas.gd"),
	&"protosynthesis": _Paradox,
	&"quark_drive": _Paradox,
	&"commander": preload("res://addons/wildgrass/battle/abilities/commander.gd"),
	&"opportunist": preload("res://addons/wildgrass/battle/abilities/opportunist.gd"),
	&"poison_puppeteer": preload("res://addons/wildgrass/battle/abilities/poison_puppeteer.gd"),
}


static func register(battles: WgBattlesService) -> void:
	for symbol: StringName in ABILITIES:
		battles.register_effect(&"ability", symbol, ABILITIES[symbol])
