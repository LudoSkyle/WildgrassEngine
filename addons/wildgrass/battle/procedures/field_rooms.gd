## Moves putting an effect on the field for turns (design 41, batch 25),
## as the reference's, once per use whatever their targets: Gravity
## (`effects/gravity.gd`) and Ion Deluge (`effects/ion_deluge.gd`, "A
## deluge of ions showers the battlefield!", 18:257) fail, "But it
## failed!", while theirs is on; Trick Room (`effects/trick_room.gd`,
## "{pokemon} twisted the dimensions!", 19:860) and Wonder Room
## (`effects/wonder_room.gd`: its targets, `all_pokemon`, its user
## included, but those out of reach, as the reference's) end theirs, with
## its ending words only.
## Why: Better than the reference: used again, they end theirs at once,
## as Magic Room (`magic_room.gd`); the reference ends them unsaid and
## says so at the end of the turn.
extends WgMoveProcedure

const _Gravity := preload("res://addons/wildgrass/battle/effects/gravity.gd")
const _TrickRoom := preload("res://addons/wildgrass/battle/effects/trick_room.gd")
const _WonderRoom := preload("res://addons/wildgrass/battle/effects/wonder_room.gd")
const _PlasmaFists := preload("res://addons/wildgrass/battle/procedures/plasma_fists.gd")

## The effect each move brings, by its procedure.
const BROUGHT: Dictionary[StringName, StringName] = {
	&"gravity": &"gravity",
	&"ion_deluge": &"ion_deluge",
	&"trick_room": &"trick_room",
	&"wonder_room": &"wonder_room",
}
## Those ended when used again; the others fail.
const TOGGLED: Array[StringName] = [&"trick_room", &"wonder_room"]


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var on := _BattleField.on_field(battle, BROUGHT[move.effect])
	if on != null:
		if not move.effect in TOGGLED:
			battle.say("wg.battle.failed")
			return false
	animate(battle, user, move, targets)
	if on != null:
		_BattleStatuses.remove_effect(battle, battle.field_effects, on)
		return true
	match move.effect:
		&"gravity":
			var gravity := _Gravity.new()
			battle.field_effects.append(gravity)
			gravity.ground(battle)
		&"ion_deluge":
			_PlasmaFists.bring(battle)
		&"trick_room":
			battle.field_effects.append(_TrickRoom.new())
			battle.say("wg.battle.trick_room", {"pokemon": user.name()}, user)
		&"wonder_room":
			var swapped: Array[WgBattler] = []
			for target in targets:
				if target.effect(&"out_of_reach") == null:
					swapped.append(target)
			var room := _WonderRoom.new(swapped)
			battle.field_effects.append(room)
			room.swap_all(battle)
	return true
