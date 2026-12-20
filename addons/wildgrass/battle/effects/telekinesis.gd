## Telekinesis's (design 41, batch 28), as the reference's: Magnet Rise's
## float (`effects/magnet_rise.gd`) till the end of the third turn, the one
## it came included; and a move but a one-hit KO can't miss its holder
## (`chance_of_hit()` of `move_procedure.gd`). As it ends, "{pokemon} was
## freed from the telekinesis!". Gravity and Smack Down end it. A holder
## Mega Evolved into Mega Gengar loses it after the next action.
extends "res://addons/wildgrass/battle/effects/magnet_rise.gd"

## The turns it lasts, the end of the turn it came included.
const LIFTED_TURNS := 3


func _init() -> void:
	name = &"telekinesis"
	counter = LIFTED_TURNS


func on_post_action_event(_battle: WgBattle) -> void:
	if holder.mega and holder.pokemon.species == &"gengar":
		kill()


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.telekinesis.ended", {"pokemon": holder.name()}, holder)
