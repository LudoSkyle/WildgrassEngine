## The procedures of design 41 from batch 17 on, by name, beside the
## service's first ones (`base_procedures.gd`): `register()` adds them.
extends RefCounted

const _Calling := preload("res://addons/wildgrass/battle/procedures/calling.gd")
const _AbilityChange := preload("res://addons/wildgrass/battle/procedures/ability_change.gd")
const _StatsEdited := preload("res://addons/wildgrass/battle/procedures/stats_edited.gd")
const _UserMarks := preload("res://addons/wildgrass/battle/procedures/user_marks.gd")
const _FieldRooms := preload("res://addons/wildgrass/battle/procedures/field_rooms.gd")
const _SideGuards := preload("res://addons/wildgrass/battle/procedures/side_guards.gd")
const _LaterHeals := preload("res://addons/wildgrass/battle/procedures/later_heals.gd")
const _SharedHeals := preload("res://addons/wildgrass/battle/procedures/shared_heals.gd")
const _Stockpile := preload("res://addons/wildgrass/battle/procedures/stockpile.gd")
const _PlusMinus := preload("res://addons/wildgrass/battle/procedures/plus_minus.gd")
const _GrassBoost := preload("res://addons/wildgrass/battle/procedures/grass_boost.gd")

const PROCEDURES: Dictionary[StringName, GDScript] = {
	&"metronome": _Calling,
	&"assist": _Calling,
	&"sleep_talk": _Calling,
	&"nature_power": _Calling,
	&"me_first": preload("res://addons/wildgrass/battle/procedures/me_first.gd"),
	&"mimic": preload("res://addons/wildgrass/battle/procedures/mimic.gd"),
	&"sketch": preload("res://addons/wildgrass/battle/procedures/sketch.gd"),
	&"spite": preload("res://addons/wildgrass/battle/procedures/spite.gd"),
	&"grudge": preload("res://addons/wildgrass/battle/procedures/grudge.gd"),
	&"encore": preload("res://addons/wildgrass/battle/procedures/encore.gd"),
	&"torment": preload("res://addons/wildgrass/battle/procedures/torment.gd"),
	&"imprison": preload("res://addons/wildgrass/battle/procedures/imprison.gd"),
	&"snatch": preload("res://addons/wildgrass/battle/procedures/snatch.gd"),
	&"magic_coat": preload("res://addons/wildgrass/battle/procedures/magic_coat.gd"),
	&"camouflage": preload("res://addons/wildgrass/battle/procedures/camouflage.gd"),
	&"change_type": preload("res://addons/wildgrass/battle/procedures/change_type.gd"),
	&"conversion": preload("res://addons/wildgrass/battle/procedures/conversion.gd"),
	&"conversion2": preload("res://addons/wildgrass/battle/procedures/conversion_2.gd"),
	&"reflect_type": preload("res://addons/wildgrass/battle/procedures/reflect_type.gd"),
	&"entrainment": _AbilityChange,
	&"simple_beam": _AbilityChange,
	&"worry_seed": _AbilityChange,
	&"role_play": _AbilityChange,
	&"skill_swap": _AbilityChange,
	&"power_split": _StatsEdited,
	&"guard_split": _StatsEdited,
	&"speed_swap": _StatsEdited,
	&"power_trick": _StatsEdited,
	&"power_swap": _StatsEdited,
	&"guard_swap": _StatsEdited,
	&"heart_swap": _StatsEdited,
	&"psych_up": preload("res://addons/wildgrass/battle/procedures/psych_up.gd"),
	&"topsy_turvy": preload("res://addons/wildgrass/battle/procedures/topsy_turvy.gd"),
	&"charge": _UserMarks,
	&"focus_energy": _UserMarks,
	&"minimize": _UserMarks,
	&"autotomize": _UserMarks,
	&"acupressure": preload("res://addons/wildgrass/battle/procedures/acupressure.gd"),
	&"bellydrum": preload("res://addons/wildgrass/battle/procedures/belly_drum.gd"),
	&"captivate": preload("res://addons/wildgrass/battle/procedures/captivate.gd"),
	&"toxic_thread": preload("res://addons/wildgrass/battle/procedures/toxic_thread.gd"),
	&"gravity": _FieldRooms,
	&"ion_deluge": _FieldRooms,
	&"trick_room": _FieldRooms,
	&"wonder_room": _FieldRooms,
	&"tailwind": _SideGuards,
	&"lucky_chant": _SideGuards,
	&"mist": _SideGuards,
	&"crafty_shield": _SideGuards,
	&"wish": _LaterHeals,
	&"healing_wish": _LaterHeals,
	&"lunar_dance": _LaterHeals,
	&"roost": _SharedHeals,
	&"shore_up": _SharedHeals,
	&"floral_healing": _SharedHeals,
	&"purify": preload("res://addons/wildgrass/battle/procedures/purify.gd"),
	&"stockpile": _Stockpile,
	&"split_up": _Stockpile,
	&"swallow": _Stockpile,
	&"ingrain": preload("res://addons/wildgrass/battle/procedures/ingrain.gd"),
	&"nightmare": preload("res://addons/wildgrass/battle/procedures/nightmare.gd"),
	&"telekinesis": preload("res://addons/wildgrass/battle/procedures/telekinesis.gd"),
	&"miracle_eye": preload("res://addons/wildgrass/battle/procedures/foresight.gd"),
	&"electrify": preload("res://addons/wildgrass/battle/procedures/electrify.gd"),
	&"powder": preload("res://addons/wildgrass/battle/procedures/powder.gd"),
	&"pain_split": preload("res://addons/wildgrass/battle/procedures/pain_split.gd"),
	&"psycho_shift": preload("res://addons/wildgrass/battle/procedures/psycho_shift.gd"),
	&"memento": preload("res://addons/wildgrass/battle/procedures/memento.gd"),
	&"strength_sap": preload("res://addons/wildgrass/battle/procedures/strength_sap.gd"),
	&"venom_drench": preload("res://addons/wildgrass/battle/procedures/venom_drench.gd"),
	&"gear_up": _PlusMinus,
	&"magnetic_flux": _PlusMinus,
	&"flower_shield": _GrassBoost,
	&"rototiller": _GrassBoost,
	&"teleport": preload("res://addons/wildgrass/battle/procedures/teleport.gd"),
	&"chilly_reception": preload("res://addons/wildgrass/battle/procedures/chilly_reception.gd"),
	&"beat_up": preload("res://addons/wildgrass/battle/procedures/beat_up.gd"),
	&"parting_shot": preload("res://addons/wildgrass/battle/procedures/parting_shot.gd"),
}


## Gives `battles` each procedure here.
static func register(battles: WgBattlesService) -> void:
	for name: StringName in PROCEDURES:
		battles.register_procedure(name, PROCEDURES[name])
	preload("res://addons/wildgrass/battle/field_and_team_procedures.gd").register(battles)
	preload("res://addons/wildgrass/battle/newer_procedures.gd").register(battles)
