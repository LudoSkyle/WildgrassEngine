## Whom a move reaches (feature 33, step 8), as the reference's targets:
## a move's `target` kind, the side and position aimed at, and who stands
## there. In a double battle every Pokémon is adjacent to the others. Each
## takes the battle.
extends RefCounted

const _CenterOfAttention := preload("res://addons/wildgrass/battle/effects/center_of_attention.gd")

## The kinds the player is asked a target for, when more than one can be.
const ASKED: Array[StringName] = [
	&"adjacent_pokemon",
	&"adjacent_foe",
	&"any_other_pokemon",
	&"adjacent_ally",
	&"user_or_adjacent_ally",
]
## The kinds that reach the user alone, or its side's together.
const ON_USER: Array[StringName] = [&"user", &"all_ally"]
## The kinds that reach every foe; with the ally too.
const ALL_FOES: Array[StringName] = [&"adjacent_all_foe", &"all_foe"]
const ALL_OTHERS: Array[StringName] = [&"adjacent_all_pokemon", &"all_pokemon"]


## The allies of `battler` on the field, alive: its partner in a double.
static func allies_of(battle: WgBattle, battler: WgBattler) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for other in battle.fighting():
		if other.side == battler.side and other != battler:
			found.append(other)
	return found


## Who `user` may aim `move` at, as the player is asked: the foes, and the
## ally for a kind that reaches it; the user itself for one that may
## (`user_or_adjacent_ally`). Empty when its kind asks nothing (all foes,
## its own side), when nobody stands to be aimed at, or in a single battle.
static func choosable(battle: WgBattle, user: WgBattler, move: WgMove) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	if not battle.setup.double or move == null or move.target not in ASKED:
		return found
	if move.target == &"user_or_adjacent_ally":
		found.append(user)
	if move.target not in [&"adjacent_ally", &"user_or_adjacent_ally"]:
		found.append_array(battle.foes_of(user))
	if move.target != &"adjacent_foe":
		found.append_array(allies_of(battle, user))
	return found


## Whom `move` of `user`, aimed at `position` of `side`, reaches now, alive.
## A move on its user's side: the user (with its ally for `all_ally` in a
## double), or the ally aimed at. One on every foe, or every Pokémon but the
## user: all of them. One target: the one aimed at; a foe fallen, the
## other foe standing; the partner fallen, none (never the other side, as
## the reference). A random foe is drawn among two. A foe aimed at alone
## may be the center of attention's instead (Follow Me).
static func targets(
	battle: WgBattle, user: WgBattler, move: WgMove, side: int, position: int
) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	var kind := move.target
	if kind in ON_USER or kind == &"user_or_adjacent_ally":
		found.append(user)
		if kind == &"all_ally":
			found.append_array(allies_of(battle, user))
		elif kind == &"user_or_adjacent_ally" and side == user.side:
			var aimed := battle.active(side, position)
			if aimed != null and aimed != user and aimed.is_alive() and aimed.on_field():
				found = [aimed]
		return found
	# In a single battle it aims as a move on a foe, as before doubles.
	if kind == &"adjacent_ally" and battle.setup.double:
		return allies_of(battle, user)
	var foes := battle.foes_of(user)
	if kind in ALL_FOES:
		return foes
	if kind in ALL_OTHERS:
		found.assign(foes)
		found.append_array(allies_of(battle, user))
		return found
	if kind == &"random_foe" and foes.size() > 1:
		found.append(foes[battle.random.randi_range(0, foes.size() - 1)])
		return _drawn(battle, user, move, found)
	var aimed := _aimed(battle, user, side, position)
	if aimed == null and side == user.side:
		return found
	if aimed == null and not foes.is_empty():
		aimed = foes[0]
	if aimed == null:
		return found
	found.append(aimed)
	return _drawn(battle, user, move, found)


## `found`, one aimed at alone, or the foe drawing `move` to itself
## (Follow Me, Rage Powder: `effects/center_of_attention.gd`).
static func _drawn(
	battle: WgBattle, user: WgBattler, move: WgMove, found: Array[WgBattler]
) -> Array[WgBattler]:
	if found[0].side == user.side:
		return found
	for foe in battle.foes_of(user):
		var center := foe.effect(&"center_of_attention") as _CenterOfAttention
		if center != null and center.draws(battle, user, move):
			var drawn: Array[WgBattler] = [foe]
			return drawn
	return found


## The one standing at `position` of `side` that is not `user`; null if
## none.
static func _aimed(battle: WgBattle, user: WgBattler, side: int, position: int) -> WgBattler:
	var aimed := battle.active(side, position)
	if aimed != null and aimed != user and aimed.is_alive() and aimed.on_field():
		return aimed
	return null
