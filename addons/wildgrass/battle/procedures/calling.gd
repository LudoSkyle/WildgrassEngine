## The moves calling another (design 41, batch 17), as the reference's,
## and the helper every caller uses (`call_move()`). The move called is
## drawn from those the `battle` config's `calling` lists leave: Metronome,
## any move of the data, "Waggling a finger let it use {move}!" (18:126)
## in place of "used"; Assist, a move of another of its party (its
## trainer's, fainted or not); Sleep Talk, one of its user's own, only
## while it acts asleep (asleep, or of Comatose); Nature Power, the move of
## the battle's place (`current_place()` of `WgBattle`), "Nature Power
## turned into {move}!" (18:127). None: "But it failed!".
extends WgMoveProcedure

const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")

## The line said in place of "used" for the move called, by caller.
const USED_LINES: Dictionary[StringName, String] = {
	&"metronome": "wg.battle.metronome",
	&"nature_power": "wg.battle.nature_power",
}


## Sleep Talk only while its user acts asleep; Assist, Sleep Talk and
## Nature Power with a move to call (Metronome's, drawn from the data, is
## looked for as it plays).
func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if not super(battle, user, move):
		return false
	if move.effect == &"sleep_talk" and not WgBattle.acts_asleep(user):
		return false
	return move.effect == &"metronome" or not callable_moves(battle, user, move).is_empty()


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var found := callable_moves(battle, user, move)
	if found.is_empty() or not usable(battle, user, move):
		battle.say("wg.battle.failed")
		return false
	# Its own animation, then the move it calls plays its own.
	animate(battle, user, move, targets)
	var called := found[battle.random.randi_range(0, found.size() - 1)]
	call_move(battle, user, called, USED_LINES.get(move.effect, ""))
	return true


## The moves `move` of `user` may call, each once, in their order; none
## left out by the `battle` config's `calling` lists.
func callable_moves(battle: WgBattle, user: WgBattler, move: WgMove) -> Array[WgMove]:
	var found: Array[WgMove] = []
	if battle.moves == null:
		return found
	var calling := battle.config.calling
	if move.effect == &"metronome":
		for known in battle.moves.all():
			if not String(known.id) in calling.metronome_excluded:
				found.append(known)
		return found
	var slots: Array[WgMoveSlot] = []
	var excluded: Array[String] = []
	var ids: Array[StringName] = []
	if move.effect == &"assist":
		for other: WgBattler in battle.sides[user.side]:
			if other != user and other.trainer_index == user.trainer_index:
				slots.append_array(other.moves)
		excluded = calling.assist_excluded
	elif move.effect == &"sleep_talk":
		slots = user.moves
		excluded = calling.sleep_talk_excluded
	else:
		var place := String(battle.current_place())
		ids.append(StringName(calling.nature_power_moves.get(place, "")))
	for slot in slots:
		ids.append(slot.move)
	for id in ids:
		if battle.moves.has(id) and not String(id) in excluded:
			var known := battle.moves.find(id)
			if not known in found:
				found.append(known)
	return found


## `user` uses `called`, as another move calls it: without its PP, nothing
## stopping it, remembered before its caller (`use_move()` of `WgBattle`,
## not `stoppable`), `used_line` said in place of "used" if given. It aims
## at one it may reach drawn at random, a foe if it may, as the reference's.
## Its own conditions still hold (Fling with no item fails).
static func call_move(battle: WgBattle, user: WgBattler, called: WgMove, used_line := "") -> void:
	var aimed := _BattleTargets.reachable(battle, user, called)
	var foes := aimed.filter(func(other: WgBattler) -> bool: return other.side != user.side)
	if not foes.is_empty():
		aimed.assign(foes)
	var side := 1 - user.side
	var position := 0
	if not aimed.is_empty():
		var drawn := battle.random.randi_range(0, aimed.size() - 1)
		side = aimed[drawn].side
		position = aimed[drawn].position
	battle.use_move(user, called, -1, side, position, false, used_line)
