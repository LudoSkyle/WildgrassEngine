## `relic_song` (design 41, batch 9): `basic`; then a Meloetta that used
## it turns form, Aria to Pirouette and back, "{pokemon} changed Forme!"
## said; not when Sheer Force takes its sleep off. It takes Aria back as it
## leaves the field (`left_field()` of `battle_forms.gd`). The reference
## turns it to Pirouette only (design 41, MOV-235).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")

## The species it turns.
const SPECIES := &"meloetta"


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	super(battle, user, move, targets)
	if (
		user.pokemon.species == SPECIES
		and not (user.ability == &"sheer_force" and has_added_effect(user, move))
	):
		_BattleForms.change(battle, user, 1 - user.look_form())
		battle.say("wg.battle.changed_form", {"pokemon": user.name()})
	return true
