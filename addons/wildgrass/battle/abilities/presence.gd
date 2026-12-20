## Download, Forewarn and Pressure (design 41, batch 41), as the
## reference's, as the holder comes in:
## - Download: a foe standing drawn, its banner, then the holder's Attack
##   +1 if that foe's Defense is lower than its Special Defense, else its
##   Special Attack +1;
## - Forewarn: each foe's strongest move by its power (a tie drawn), the
##   strongest of them (a tie drawn): its banner and "It was alerted to
##   {pokemon}'s {move}!" (19:433); nothing if its power is 0;
## - Pressure: its banner and "{pokemon} is exerting its pressure!"
##   (19:487); each move of a foe then costs 1 PP more (`pp_cost()`), any
##   move, as the reference's.
extends WgAbilityEffect

const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


## The PP `user`'s move costs: 2 while a foe standing on the field has
## Pressure, else 1.
static func pp_cost(battle: WgBattle, user: WgBattler) -> int:
	for foe in battle.foes_of(user):
		if foe.ability == &"pressure":
			return 2
	return 1


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	match name:
		&"download":
			_download(battle)
		&"forewarn":
			_forewarn(battle)
		&"pressure":
			show_banner(battle)
			battle.say("wg.battle.pressure", {"pokemon": holder.name()}, holder)


func _download(battle: WgBattle) -> void:
	var foes := battle.foes_of(holder)
	if foes.is_empty():
		return
	var foe: WgBattler = foes[battle.random.randi_range(0, foes.size() - 1)]
	var defense := _BattleFormulas.stat_of(battle, foe, &"defense")
	var special := _BattleFormulas.stat_of(battle, foe, &"special_defense")
	show_banner(battle)
	var stat := &"attack" if defense < special else &"special_attack"
	_BattleStatuses.change_stage(battle, holder, stat, 1, holder)


func _forewarn(battle: WgBattle) -> void:
	var found: Array = []
	for foe in battle.foes_of(holder):
		var strongest := _strongest(battle, _known(battle, foe))
		if strongest != null:
			found.append([foe, strongest])
	var best: Array = []
	for each: Array in _shuffled(battle, found):
		if best.is_empty() or (each[1] as WgMove).power > (best[1] as WgMove).power:
			best = each
	if best.is_empty() or (best[1] as WgMove).power <= 0:
		return
	var foe: WgBattler = best[0]
	show_banner(battle)
	battle.say("wg.battle.forewarn", {"pokemon": foe.name(), "move": (best[1] as WgMove).name}, foe)


## `foe`'s moves known to the battle.
func _known(battle: WgBattle, foe: WgBattler) -> Array:
	var known: Array = []
	for slot in foe.moves:
		var move: WgMove = battle.moves.find(slot.move) if battle.moves != null else null
		if move != null:
			known.append(move)
	return known


## The move of the highest power among `moves`, a tie drawn; none if empty.
func _strongest(battle: WgBattle, moves: Array) -> WgMove:
	var best: WgMove = null
	for move: WgMove in _shuffled(battle, moves):
		if best == null or move.power > best.power:
			best = move
	return best


## `items` in an order drawn, as the reference's shuffle.
static func _shuffled(battle: WgBattle, items: Array) -> Array:
	var left := items.duplicate()
	var drawn: Array = []
	while not left.is_empty():
		drawn.append(left.pop_at(battle.random.randi_range(0, left.size() - 1)))
	return drawn
