## `bind` (feature 33, step 5c): `basic`; once it has hit, each target not
## yet bound is bound for 4 or 5 turns (the `battle` config's
## `bind_turns`, one draw for all; its user holding a Grip Claw,
## `grip_claw_turns`), "{pokemon} was squeezed by {user}!"
## (the key `wg.battle.bind.<move>`; `.by_foe` for the player's Pokémon
## bound by a trainer's). See the effect `bound`.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Bound := preload("res://addons/wildgrass/battle/effects/bound.gd")


## Always, with no draw, as the reference's: a target bound already is
## left as it is.
func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var turns := battle.config.bind_turns
	var drawn := turns[battle.random.randi_range(0, turns.size() - 1)]
	if user.active_item(battle) == &"grip_claw":
		drawn = battle.config.grip_claw_turns
	for target in targets:
		if not target.is_alive() or target.effect(&"bind") != null:
			continue
		target.add_effect(_Bound.new(user, move, drawn))
		battle.events.append(
			WgBattleEvent.message(
				words(move, user, target), {"pokemon": target.name(), "user": user.name()}, target
			)
		)
	return true


## Its words' key: by the target's side; the player's Pokémon bound by a
## trainer's, `.by_foe`.
static func words(move: WgMove, user: WgBattler, target: WgBattler) -> String:
	var base := "wg.battle.bind." + String(move.id)
	if user.key(base).ends_with(".foe"):
		return base + ".by_foe"
	return target.key(base)
