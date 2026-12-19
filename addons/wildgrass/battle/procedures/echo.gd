## `echo` (design 41, batch 6), Echoed Voice, as the reference's: 40 more
## power for each turn in a row it was used before this one, by any
## Pokémon (`effects/echoed_voice.gd`), 200 at most. Each use counts, as it
## starts: one its user is kept from (asleep), with no target or missing
## too.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _EchoedVoice := preload("res://addons/wildgrass/battle/effects/echoed_voice.gd")
## The power added for each turn.
const STEP := 40
## Its highest power.
const MOST := 200


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var echo := _echo(battle)
	var turns := echo.turns if echo != null else 0
	return mini(super(battle, user, target, move) + STEP * turns, MOST)


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	_heard(battle)
	return super(battle, user, move, targets)


func on_failure(
	battle: WgBattle,
	_user: WgBattler,
	_move: WgMove,
	_targets: Array[WgBattler],
	_reason: StringName
) -> void:
	_heard(battle)


## This turn's use kept on the field's echo, one made if none.
static func _heard(battle: WgBattle) -> void:
	var echo := _echo(battle)
	if echo == null:
		echo = _EchoedVoice.new()
		battle.field_effects.append(echo)
	echo.used = true


static func _echo(battle: WgBattle) -> _EchoedVoice:
	for effect in battle.field_effects:
		# A dead one is gone by then (`count_down()` of `battle_field.gd`).
		if effect.name == &"echoed_voice":
			return effect as _EchoedVoice
	return null
