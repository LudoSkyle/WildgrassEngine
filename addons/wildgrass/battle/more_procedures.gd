## The procedures of design 41 from batch 17 on, by name, beside the
## service's own (`PROCEDURES` of `battles.gd`): `register()` adds them.
extends RefCounted

const _Calling := preload("res://addons/wildgrass/battle/procedures/calling.gd")

const PROCEDURES: Dictionary[StringName, GDScript] = {
	&"metronome": _Calling,
	&"assist": _Calling,
	&"sleep_talk": _Calling,
	&"nature_power": _Calling,
	&"me_first": preload("res://addons/wildgrass/battle/procedures/me_first.gd"),
}


## Gives `battles` each procedure here.
static func register(battles: WgBattlesService) -> void:
	for name: StringName in PROCEDURES:
		battles.register_procedure(name, PROCEDURES[name])
