## Shed Tail's doll waiting on its user's place (spec MOV-444), as the
## reference's: the next Pokémon to come there has it, a quarter of its own
## max HP (Baton Pass's, `on_baton_pass()` of `effects/substitute.gd`),
## unsaid; the entry hazards hurt it all the same.
extends WgBattleEffect

const _Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var side := 0
var position := 0


func _init(battler: WgBattler) -> void:
	name = &"shed_tail"
	side = battler.side
	position = battler.position


func on_switch_event(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == with or with.side != side or with.position != position:
		return
	battle.place_effects_at(side, position).erase(self)
	battle.events.append(_Substitute.picture(with, true))
	with.add_effect(_Substitute.new(battle, with))
