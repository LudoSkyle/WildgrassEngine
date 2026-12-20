## `magic_room` (Magic Room, design 39, batch 6), as the reference's: once
## per use, whatever its targets, Magic Room comes on the field for `TURNS`
## turns, "It created a bizarre area in which Pokémon's held items lose
## their effects!" (18:186); used while it is on, it ends it, with its
## ending words only.
extends WgMoveProcedure

const _MagicRoom := preload("res://addons/wildgrass/battle/effects/magic_room.gd")

const TURNS := 5


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	animate(battle, user, move, targets)
	for effect: WgBattleEffect in battle.field_effects:
		if effect.name == &"magic_room":
			_BattleStatuses.remove_effect(battle, battle.field_effects, effect)
			return true
	battle.field_effects.append(_MagicRoom.new(TURNS))
	battle.say("wg.battle.magic_room")
	return true
