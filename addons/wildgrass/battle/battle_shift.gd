## Two Pokémon of a side changing places (feature 33), as the reference's:
## a triple's Shift, an end's Pokémon to the middle and the middle's to
## that end; both moving to the middle once one is left on each side, two
## places apart; Ally Switch (`procedures/ally_switch.gd`). The places'
## effects stay with the places. Each takes the battle.
extends RefCounted

const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")

## A triple's middle place.
const MIDDLE := 1


## True if `battler` may shift this turn: in a triple, at an end, alive on
## the field, nothing holding it in (as a switch, Wrap), its words unsaid.
static func can_shift(battle: WgBattle, battler: WgBattler) -> bool:
	return (
		battle.places() == 3
		and battler.position != MIDDLE
		and battler.on_field()
		and battler.is_alive()
		and not _BattleAi.held_unsaid(battle, battler)
	)


## `battler` moves to the middle, "{pokemon} moved to the center!" (a foe's,
## a wild one's too, "The opposing {pokemon} moved to the center!"), the middle's Pokémon to
## its place, fainted or not; both have just shifted until the next
## turn's end. Fainted first, nothing.
static func shift(battle: WgBattle, battler: WgBattler) -> void:
	if not battler.is_alive():
		return
	var key := "wg.battle.shift" if battler.side == 0 else "wg.battle.shift.foe"
	battle.say(key, {"pokemon": battler.name()})
	var other := battle.active(battler.side, MIDDLE)
	swap(battle, battler, other, &"shift")
	battler.shifted = true
	if other != null:
		other.shifted = true


## `battler` and `other` change places (none at the other's: to the
## middle), a `swap` event, `what` how (`shift`, `ally_switch`).
static func swap(battle: WgBattle, battler: WgBattler, other: WgBattler, what: StringName) -> void:
	var place := battler.position
	battler.position = other.position if other != null else MIDDLE
	if other != null:
		other.position = place
	var event := WgBattleEvent.of(&"swap", battler)
	event.what = what
	event.values = {"other": other}
	battle.events.append(event)


## At a triple's turn's end: none has just shifted any more, then, with
## one Pokémon on the field on each side, two places apart, both shift to
## the middle, the player's first; never while the player has one to send
## in (`waiting`).
static func end_turn(battle: WgBattle, waiting: bool) -> void:
	if battle.places() != 3:
		return
	for side in 2:
		for battler: WgBattler in battle.sides[side]:
			battler.shifted = false
	if waiting:
		return
	var standing: Array[WgBattler] = []
	for side in 2:
		var own := battle.fighting().filter(
			func(battler: WgBattler) -> bool: return battler.side == side
		)
		if own.size() != 1:
			return
		standing.append(own[0])
	if absi(standing[0].position - standing[1].position) != 2:
		return
	for battler in standing:
		shift(battle, battler)
