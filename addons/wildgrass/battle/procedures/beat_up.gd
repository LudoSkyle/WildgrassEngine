## `beat_up` (design 41, batch 29): Beat Up, as the reference's: a blow
## from each Pokémon of its user's side standing, its status or not, in
## the side's order, on each target still standing; they stop once none
## stands. Each blow's power is the striker's species' base Attack / 10 +
## 5, as the main games (the reference: its Attack in battle); each draws
## its own critical hit and random factor. The effectiveness is said at
## the last blow, or the one that knocks its target out, as the
## multi-hit moves; then "Hit {count} time(s)!". A doll takes its blows
## until it fades, the next hitting its Pokémon.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## A blow's power: the striker's base Attack divided by it, plus `ADDED`.
const PART := 10
const ADDED := 5

## The Pokémon striking now, null between moves.
var _striker: WgBattler


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var strikers := strikers_of(battle, user)
	var count := 0
	for striker in strikers:
		if not targets.any(_alive):
			break
		count += 1
		if count > 1:
			# Its animation again for each blow after the first, as the reference's.
			animate(battle, user, move, targets)
		_striker = striker
		for target in targets:
			if not target.is_alive():
				continue
			var critical := is_critical(battle, user, target, move)
			var dealt := damage_of(battle, user, target, move, critical)
			_BattleFormulas.hurt_by_move(
				battle,
				user,
				move,
				target,
				dealt,
				critical,
				effectiveness_of(battle, user, target, move),
				count == strikers.size() or dealt >= target.hp
			)
	_striker = null
	battle.say("wg.battle.hit_times", {"count": count, "plural": count != 1})
	return true


## The power of the blow striking now; out of a move (the AI's weighing),
## all its blows' together.
func power_of(battle: WgBattle, user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	if _striker != null:
		return strength(_striker)
	var total := 0
	for striker in strikers_of(battle, user):
		total += strength(striker)
	return total


## Who strikes: each of `user`'s side standing, its status or not, an egg
## never.
static func strikers_of(battle: WgBattle, user: WgBattler) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for battler: WgBattler in battle.sides[user.side]:
		if battler.is_alive() and not battler.pokemon.is_egg():
			found.append(battler)
	return found


## `striker`'s blow's power: its species' base Attack in its form
## (Schooling's), not the one it transformed into, / `PART` + `ADDED`.
static func strength(striker: WgBattler) -> int:
	var own := striker.pokemon
	var kept := own.form
	own.form = striker.form
	var stats := own.form_data().base_stats
	var attack: int = stats[&"attack"] if stats.has(&"attack") else 0
	own.form = kept
	@warning_ignore("integer_division")
	return attack / PART + ADDED


func _alive(target: WgBattler) -> bool:
	return target.is_alive()
