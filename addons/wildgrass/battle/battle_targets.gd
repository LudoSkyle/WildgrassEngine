## Whom a move reaches (feature 33, step 8), as the reference's targets:
## a move's `target` kind, the side and position aimed at, and who stands
## there. Places next to each other are adjacent: in a double every
## Pokémon; in a triple, the middle to all, an end not to the far end.
## Each takes the battle.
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


## The allies of `battler` on the field, alive: its partner in a double,
## the two others in a triple.
static func allies_of(battle: WgBattle, battler: WgBattler) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for other in battle.fighting():
		if other.side == battler.side and other != battler:
			found.append(other)
	return found


## True if `move` of `user` needs an ally next to it and has none (the
## `battle` config's `ally_only_moves`: Aromatic Mist, Hold Hands), as the
## main games: it fails.
static func lacks_ally(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return (
		String(move.id) in battle.config.ally_only_moves
		and near(user, allies_of(battle, user)).is_empty()
	)


## Those of `others` next to `battler`: one place apart at most, as the
## reference reads places, on either side (a triple's middle reaches all,
## its ends never each other's far end).
static func near(battler: WgBattler, others: Array[WgBattler]) -> Array[WgBattler]:
	return others.filter(
		func(other: WgBattler) -> bool: return absi(other.position - battler.position) <= 1
	)


## Whom `move` of `user` may reach, as the reference's: the foes next to it
## (`adjacent_foe`, `adjacent_all_foe`), with its allies next to it
## (`adjacent_pokemon`, `adjacent_all_pokemon`); every foe (`all_foe`,
## `random_foe`), with every ally (`any_other_pokemon`), and itself last
## (`all_pokemon`: Perish Song, Wonder Room…); every ally (`adjacent_ally`,
## as the reference; `all_ally_but_user`); itself and the allies next to it
## (`user_or_adjacent_ally`).
static func reachable(battle: WgBattle, user: WgBattler, move: WgMove) -> Array[WgBattler]:
	var kind := move.target
	var foes := battle.foes_of(user)
	var allies := allies_of(battle, user)
	var found: Array[WgBattler] = []
	if kind == &"user_or_adjacent_ally":
		found.append(user)
		found.append_array(near(user, allies))
	elif kind in [&"adjacent_ally", &"all_ally_but_user"]:
		found.assign(allies)
	elif kind in [&"all_foe", &"random_foe"]:
		found.assign(foes)
	elif kind in [&"any_other_pokemon", &"all_pokemon"]:
		found.assign(foes)
		found.append_array(allies)
		if kind == &"all_pokemon":
			found.append(user)
	elif kind in [&"adjacent_pokemon", &"adjacent_all_pokemon"]:
		found.assign(near(user, foes))
		found.append_array(near(user, allies))
	else:
		found.assign(near(user, foes))
	return found


## Who `user` may aim `move` at, as the player is asked: those it may reach
## (`reachable()`), its foes first. Empty when its kind asks nothing (all
## foes, its own side), when nobody stands to be aimed at, or in a single
## battle.
static func choosable(battle: WgBattle, user: WgBattler, move: WgMove) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	if battle.places() < 2 or move == null or move.target not in ASKED:
		return found
	var reached := reachable(battle, user, move)
	if user in reached:
		found.append(user)
	for other in reached:
		if other.side != user.side:
			found.append(other)
	for other in reached:
		if other.side == user.side and other != user:
			found.append(other)
	return found


## Whom `move` of `user`, aimed at `position` of `side`, reaches now, alive.
## A move on its user's side: the user (with its allies for `all_ally`);
## its allies alone, none in a single battle (`all_ally_but_user`).
## One on several: all it may reach (`reachable()`). One target, as the
## reference's: the one aimed at; fallen, the one next to its place on its
## side, else any of that side it may reach; none there, none (never the
## other side; a move on an ally aims at its side wherever aimed). A
## random foe is drawn among all. A foe aimed at alone may be the center
## of attention's instead (Follow Me).
static func targets(
	battle: WgBattle, user: WgBattler, move: WgMove, side: int, position: int
) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	var kind := move.target
	if kind in ON_USER:
		found.append(user)
		if kind == &"all_ally":
			found.append_array(allies_of(battle, user))
		return found
	if kind == &"all_ally_but_user":
		return allies_of(battle, user)
	if kind == &"user_or_adjacent_ally" and side != user.side:
		found.append(user)
		return found
	# In a single battle it aims as a move on a foe, as before doubles;
	# else at an ally, wherever it was aimed.
	if kind == &"adjacent_ally" and battle.places() < 2:
		kind = &"adjacent_foe"
	elif kind == &"adjacent_ally":
		side = user.side
	var reached := reachable(battle, user, move) if kind == move.target else battle.foes_of(user)
	if kind in ALL_FOES or kind in ALL_OTHERS:
		return reached
	if kind == &"random_foe" and reached.size() > 1:
		found.append(reached[battle.random.randi_range(0, reached.size() - 1)])
		return _drawn(battle, user, move, found)
	# Aimed at the place it shifted to this turn: none, as the reference.
	if user.shifted and side == user.side and position == user.position:
		return found
	var aimed := _aimed(reached, side, position)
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
	for foe in near(user, battle.foes_of(user)):
		var center := foe.effect(&"center_of_attention") as _CenterOfAttention
		if center != null and center.draws(battle, user, move):
			var drawn: Array[WgBattler] = [foe]
			return drawn
	return found


## Of `reached`, the one at `position` of `side`; else the first next to
## that place, then the first of that side, by places; null if none.
static func _aimed(reached: Array[WgBattler], side: int, position: int) -> WgBattler:
	var of_side := reached.filter(func(other: WgBattler) -> bool: return other.side == side)
	of_side.sort_custom(func(a: WgBattler, b: WgBattler) -> bool: return a.position < b.position)
	for distance in 2:
		for other: WgBattler in of_side:
			if absi(other.position - position) == distance:
				return other
	return of_side[0] if not of_side.is_empty() else null
