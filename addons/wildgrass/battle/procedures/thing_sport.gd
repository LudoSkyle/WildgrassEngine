## `thing_sport` (feature 33, step 5d): Mud Sport and Water Sport weaken
## Electric and Fire moves on the field, "Electricity's power was
## weakened!"; it fails while its effect is on the field, as the
## reference's.
extends WgMoveProcedure

const _Sport := preload("res://addons/wildgrass/battle/effects/sport.gd")
## The type each one weakens.
const WEAKENED: Dictionary[StringName, StringName] = {
	&"mud_sport": &"electric",
	&"water_sport": &"fire",
}
## Their words.
const WORDS: Dictionary[StringName, String] = {
	&"mud_sport": "wg.battle.mud_sport",
	&"water_sport": "wg.battle.water_sport",
}


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not WEAKENED.has(move.id) or _on_field(battle, move.id):
		battle.say("wg.battle.failed")
		return false
	animate(battle, user, move, targets)
	battle.field_effects.append(_Sport.new(battle, move.id, WEAKENED[move.id]))
	battle.say(WORDS[move.id])
	return true


static func _on_field(battle: WgBattle, sport: StringName) -> bool:
	for effect: WgBattleEffect in battle.field_effects:
		if effect.name == sport and not effect.is_dead():
			return true
	return false
