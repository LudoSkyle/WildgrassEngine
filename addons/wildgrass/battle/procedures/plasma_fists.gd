## `plasma_fists` (design 41, batch 12): Plasma Fists, as the reference's:
## `basic`, then, sure, Ion Deluge on the field for the rest of the turn
## (`bring()`): "A deluge of ions showers the battlefield!" (18:257). With
## Ion Deluge already on, only the blow.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _IonDeluge := preload("res://addons/wildgrass/battle/effects/ion_deluge.gd")


func effect_working(
	battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return not is_on(battle)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	bring(battle)
	return true


## True if Ion Deluge is on the field.
static func is_on(battle: WgBattle) -> bool:
	for effect: WgBattleEffect in battle.field_effects:
		if effect.name == &"ion_deluge":
			return true
	return false


## Ion Deluge comes on the field till the end of the turn, said.
static func bring(battle: WgBattle) -> void:
	battle.field_effects.append(_IonDeluge.new())
	battle.say("wg.battle.ion_deluge")
