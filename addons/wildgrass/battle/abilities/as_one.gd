## As One (design 39), as the reference's: Moxie's stage on a foe it made
## faint, Chilling Neigh's Attack for its form 1 (Ice Rider), Grim
## Neigh's Special Attack for its form 2 (Shadow Rider), none for another;
## as its holder comes in, its banner and "{pokemon} has two Abilities!"
## (59:2062), not Unnerve's words, as the reference's. Its foes' berries
## stay uneaten (`healing_berry.gd` reads it by its id).
extends "res://addons/wildgrass/battle/abilities/moxie.gd"

## The stat each form raises.
const BY_FORM: Dictionary[int, StringName] = {1: &"attack", 2: &"special_attack"}


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	show_banner(battle)
	battle.say("wg.battle.two_abilities", {"pokemon": holder.name()}, holder)


func boosted() -> StringName:
	return BY_FORM.get(holder.look_form(), &"")
