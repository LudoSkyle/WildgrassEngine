## A foe's mind (feature 33, step 7b), the reference's AI: what its level
## sees and may do (the `battle` config's `ai_levels`), each action it may
## take weighed, the heaviest chosen, a tie drawn. A wild Pokémon, or a
## battle with no trainer, is level 0. Each takes the battle.
extends RefCounted

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _Weighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const _Procedure := preload("res://addons/wildgrass/battle/move_procedure.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const _BattleChoosing := preload("res://addons/wildgrass/battle/battle_choosing.gd")
const _BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")
const _BattleRotation := preload("res://addons/wildgrass/battle/battle_rotation.gd")

## A status cure's weight by the status it cures; poison and burn weigh
## `1 − HP share / 4`, as the reference's.
const CURE_WEIGHTS: Dictionary[StringName, float] = {
	&"paralysis": 0.78, &"freeze": 0.85, &"sleep": 0.76
}
## The target kinds that reach one Pokémon, as the reference's: a move of
## another kind (all foes, its side, every Pokémon) is weighed on each it
## reaches, their mean taken (`spread_weight()`).
const ONE_TARGET: Array[StringName] = [
	&"any_other_pokemon",
	&"random_foe",
	&"adjacent_pokemon",
	&"adjacent_foe",
	&"user",
	&"user_or_adjacent_ally",
	&"adjacent_ally",
]
## The turns out a switch's draw counts at most (from 4, it always may).
const SWITCH_TURNS := 5
## A wild foe that runs away (`WgBattleSetup.foe_flees`): its AI's level,
## and its running's priority against moves, the reference's roaming one's.
const FLEEING_LEVEL := 3
const FLEEING_PRIORITY := -7


## The level of `mind`'s AI: its trainer's, 0 to 7 (two trainers, each
## its own, step 8); a wild foe that runs away, `FLEEING_LEVEL`; 0 with
## none.
static func level_of(battle: WgBattle, mind: WgBattler) -> int:
	var trainer := _BattleTrainer.trainer_of(battle, mind)
	if trainer != null:
		return clampi(trainer.ai, 0, 7)
	return FLEEING_LEVEL if _runs_away(battle, mind) else 0


## True if the level of `mind`'s AI sees or may do `what` (`power`,
## `effectiveness`, `kind`, `switch`, `items`, `heal`, `read_moves`…).
static func can(battle: WgBattle, what: String, mind: WgBattler) -> bool:
	var levels := battle.config.ai_levels
	var level := level_of(battle, mind)
	return level < levels.size() and what in levels[level]


## What `battler` does this turn: the battle's script's choice for it
## (`WgBattleScript.choice_of()`), else its mind's (`choose()`).
static func choice_for(battle: WgBattle, battler: WgBattler) -> WgBattleChoice:
	var script := battle.setup.battle_script
	var chosen: WgBattleChoice = script.choice_of(battle, battler) if script != null else null
	return chosen if chosen != null else choose(battle, battler)


## What `battler` does this turn: each usable move weighed and aimed
## (`_weigh_move()`), a switch, a rotation and an item when its level may;
## the heaviest, a tie drawn. When every one weighs the same (the wild AI),
## one draw over the moves, as before the AI. With no move: Struggle. A wild
## foe that runs away runs, unless held.
static func choose(battle: WgBattle, battler: WgBattler) -> WgBattleChoice:
	if _runs_away(battle, battler) and not held_unsaid(battle, battler, true):
		return WgBattleChoice.run()
	var weighed: Array[Array] = []
	for index in usable(battle, battler):
		var move: WgMove = battle.moves.find(battler.moves[index].move)
		weighed.append(_weigh_move(battle, battler, move, index))
	if weighed.is_empty():
		weighed.append(_weigh_move(battle, battler, battle.struggle(), -1))
	var moves_weights: Array[float] = []
	for each in weighed:
		moves_weights.append(each[0])
	if can(battle, "switch", battler):
		weighed.append_array(_switches(battle, battler, moves_weights))
		weighed.append_array(_rotations(battle, battler, moves_weights))
	if can(battle, "items", battler):
		weighed.append_array(_items(battle, battler))
	var chosen: WgBattleChoice = _heaviest(battle, weighed)
	if chosen.kind == &"item":
		var bag := _BattleTrainer.bag_of(battle, battler)
		bag[chosen.item] = bag.get(chosen.item, 1) - 1
		if bag[chosen.item] <= 0:
			bag.erase(chosen.item)
	return chosen


## The moves `battler` may choose: those it can use (`usable_moves()`);
## a trainer's, those whose procedure the engine has, as the reference
## never picks a move without its own. A wild Pokémon keeps them all, its
## draw as before.
static func usable(battle: WgBattle, battler: WgBattler) -> Array[int]:
	if _BattleTrainer.trainer_of(battle, battler) == null:
		return battle.usable_moves(battler)
	var found: Array[int] = []
	for index in battle.usable_moves(battler):
		var move: WgMove = battle.moves.find(battler.moves[index].move)
		if move != null and battle.procedures.has_procedure(move.effect):
			found.append(index)
	return found


## Who comes in place of `gone` (fainted, or leaving: U-turn), the
## reference's `request_switch`: the bench Pokémon (`replacements()` of
## `battle_rotation.gd`: never a rotation battle's back) whose best
## damaging move weighs most on its foe, a tie drawn; null with
## none. A horde's wild Pokémon weighs with the wild's mind
## (`level_of()`).
static func replacement(battle: WgBattle, gone: WgBattler) -> WgBattler:
	var bench := _BattleRotation.replacements(battle, gone)
	if bench.is_empty():
		return null
	var weighed: Array[Array] = []
	for each in bench:
		weighed.append([_best_blow(battle, each, _target_of(battle, gone)), each])
	return _heaviest(battle, weighed)


## The weight of `move` of `user` on `target`, as the reference's: its
## power (by its effectiveness), its kind, a procedure's own weighing,
## and a status move whose statuses can no longer work, each as the AI of
## `mind` (none: `user`) sees them.
static func move_weight(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler, mind: WgBattler = null
) -> float:
	if target == null:
		return 1.0
	var by := mind if mind != null else user
	var weighing := battle.procedures.ai_weighing_of(move.effect, level_of(battle, by))
	var weight := 1.0
	var effectiveness := 1.0
	if can(battle, "effectiveness", by) and weighing.get("effectiveness", true):
		effectiveness = _Weighing.effectiveness(battle, move, user, target)
	if can(battle, "power", by) and weighing.get("power", true):
		weight *= _power(battle, move, user, target, effectiveness)
	if can(battle, "kind", by) or weighing.get("always", false):
		var weigh: Callable = weighing.get("weigh", _Weighing.kind_weight)
		weight *= float(weigh.call(battle, move, user, target))
	return weight * _status_weight(battle, move, target)


## The power's weight: none if it can't touch its target; a status move's
## less each turn since its user came out; a damaging move's on the power
## curve.
static func _power(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler, effectiveness: float
) -> float:
	if effectiveness == 0.0:
		return 0.0
	if move.category == WgMove.Category.STATUS:
		return exp((user.came_out - battle.turn + 1) / 10.0) * effectiveness * 0.85
	var procedure: _Procedure = battle.procedures.procedure_for(move)
	var power := procedure.power_of(battle, user, target, move)
	return _Weighing.power_weight(battle, power * effectiveness)


## A status move whose every status can no longer work on `target` (it
## has one, it is confused already): drawn from 0.15 to 0.5; else 1.
static func _status_weight(battle: WgBattle, move: WgMove, target: WgBattler) -> float:
	if move.category != WgMove.Category.STATUS or move.statuses.is_empty():
		return 1.0
	for given: Dictionary in move.statuses:
		var status := StringName(str(given.get("status", "")))
		if status == &"flinch":
			return 1.0
		if status == &"confusion":
			if target.effect(&"confusion") == null:
				return 1.0
		elif target.status.is_empty():
			return 1.0
	return 0.15 + battle.random.randf() * 0.35


## Switching (`103 Switch.rb`): unless held, when its best move weighs no
## more than the danger, each bench Pokémon weighed by its best damaging
## move; not just after coming out, by a draw, unless every move weighs 0.
static func _switches(
	battle: WgBattle, battler: WgBattler, moves_weights: Array[float]
) -> Array[Array]:
	var found: Array[Array] = []
	if held_unsaid(battle, battler):
		return found
	var best: float = moves_weights.max() if not moves_weights.is_empty() else 0.0
	if best > _danger(battle, battler):
		return found
	var forced := moves_weights.all(func(weight: float) -> bool: return weight == 0.0)
	var target := _target_of(battle, battler)
	for each in _BattleTrainer.bench(battle, battler):
		if forced or _may_switch(battle, battler):
			found.append(
				[_best_blow(battle, each, target), WgBattleChoice.switch_to(each.party_index)]
			)
	return found


## In a rotation battle (feature 46), each move of one at `battler`'s
## back weighed as if it stood at the front, with that rotation chosen;
## only those heavier than the front's best move (`moves_weights`), so a
## tie keeps the front.
static func _rotations(
	battle: WgBattle, battler: WgBattler, moves_weights: Array[float]
) -> Array[Array]:
	var found: Array[Array] = []
	var best: float = moves_weights.max()
	for way: StringName in [_BattleRotation.LEFT, _BattleRotation.RIGHT]:
		if not battle.can_rotate(battler, way):
			continue
		var coming := _BattleRotation.coming(battle, battler, way)
		for index in usable(battle, coming):
			var each := _weigh_move(
				battle, coming, battle.moves.find(coming.moves[index].move), index
			)
			if each[0] > best:
				(each[1] as WgBattleChoice).rotate = way
				found.append(each)
	return found


## The danger to `battler`: the heaviest of the moves its foes used, when
## its level reads them; else a draw from 0 to 1.
static func _danger(battle: WgBattle, battler: WgBattler) -> float:
	var weights: Array[float] = []
	if can(battle, "read_moves", battler):
		for foe in battle.foes_of(battler):
			for used: Dictionary in foe.history:
				var move: WgMove = used.get("move")
				if move != null:
					weights.append(move_weight(battle, move, foe, battler, battler))
	return weights.max() if not weights.is_empty() else battle.random.randf()


## A switch soon after coming out, by a draw: `1 / floor(10 / turns^1.2)`
## (one in 10, 4, 2), always from 4 turns (no draw then).
static func _may_switch(battle: WgBattle, battler: WgBattler) -> bool:
	var turns := clampi(battle.turn - battler.came_out, 1, SWITCH_TURNS)
	return battle.random.randi_range(0, floori(10.0 / pow(turns, 1.2)) - 1) < 1


## A wild foe that runs away (`WgBattleSetup.foe_flees`) runs, its
## action's turn come: still held by then, it does nothing; else "{pokemon}
## fled from battle!", the battle over, `foe_fled`. As the reference's,
## nothing else stops it (asleep, flinching).
static func run_away(battle: WgBattle, battler: WgBattler) -> void:
	if not _runs_away(battle, battler) or held_unsaid(battle, battler, true):
		return
	battle.say("wg.battle.fled", {"pokemon": battler.name()}, battler)
	_BattleEnd.finish(battle, &"foe_fled")


static func _runs_away(battle: WgBattle, battler: WgBattler) -> bool:
	return battle.setup.foe_flees and battler.wild


## True if an effect holds `battler` in (Wrap, Mean Look), its words
## unsaid, no speed tie drawn, running away (`running`) or switching out;
## a Ghost never, nor one switching out with a Shed Shell
## (`free_to_switch()` of `battle_choosing.gd`). The effect named `passed`
## doesn't hold it (Ingrain, for Teleport).
static func held_unsaid(
	battle: WgBattle, battler: WgBattler, running := false, passed := &""
) -> bool:
	if battle.rules.ghosts_escape and battler.has_type(&"ghost"):
		return false
	if _BattleChoosing.free_to_switch(battle, battler, running):
		return false
	var said := battle.events.size()
	var held := false
	for effect in _BattleField.each_effects(battle, battle.fighting(), false):
		if effect.name != passed and effect.escape_refusal(battle, battler, false):
			held = true
			break
	battle.events.resize(said)
	return held


## Items (`104 Item.rb`), from its trainer's bag: a boost that can work;
## from the level that heals, an HP item at `ai_heal_threshold` of its HP
## or less, and a cure for its status.
static func _items(battle: WgBattle, battler: WgBattler) -> Array[Array]:
	var found: Array[Array] = []
	var rules := battle.config
	var boost := exp((battler.came_out - battle.turn + 1) / 10.0) * 0.85
	for id: String in rules.ai_boost_items:
		if _usable_item(battle, battler, id):
			found.append([boost, _item_choice(battler, id)])
	if not can(battle, "heal", battler) or battler.max_hp <= 0:
		return found
	var share := float(battler.hp) / battler.max_hp
	if share <= rules.ai_heal_threshold and battler.is_alive():
		for id: String in rules.ai_heal_items:
			if _usable_item(battle, battler, id):
				var data := _item_data(battle, id)
				var given := (
					float(data.get("hp", 0)) / battler.max_hp
					if int(data.get("hp", 0)) > 0
					else float(data.get("hp_rate", 0.0))
				)
				found.append([given * 2.0, _item_choice(battler, id)])
	if not battler.status.is_empty():
		var status := &"poison" if battler.status == &"toxic" else battler.status
		var weight: float = CURE_WEIGHTS.get(status, 1.0 - share / 4.0)
		for id: String in rules.ai_cure_items.get(String(status), []):
			if _usable_item(battle, battler, id):
				found.append([weight, _item_choice(battler, id)])
	return found


static func _usable_item(battle: WgBattle, battler: WgBattler, id: String) -> bool:
	if int(_BattleTrainer.bag_of(battle, battler).get(StringName(id), 0)) <= 0:
		return false
	var item := _item(battle, id)
	var use := battle.procedures.item_use_of(item.kind) if item != null else {}
	if use.is_empty():
		return false
	return _BattleBag.refusal_of(battle, use, item, battler).is_empty()


static func _item(battle: WgBattle, id: String) -> WgItem:
	return _BattleBag.item_of(battle, StringName(id))


static func _item_data(battle: WgBattle, id: String) -> Dictionary:
	var item := _item(battle, id)
	return item.data if item != null else {}


static func _item_choice(battler: WgBattler, id: String) -> WgBattleChoice:
	return WgBattleChoice.use_item(StringName(id), battler.party_index)


## The weight of `battler`'s best damaging move on `target`; 0 with none.
static func _best_blow(battle: WgBattle, battler: WgBattler, target: WgBattler) -> float:
	var best := 0.0
	for index in usable(battle, battler):
		var move: WgMove = battle.moves.find(battler.moves[index].move)
		if move.category != WgMove.Category.STATUS:
			best = maxf(best, move_weight(battle, move, battler, target))
	return best


## Who `move` of `user` is weighed on: `user` itself for a move on its own
## side (Recover, Reflect, Heal Bell), as the battle aims it; else its foe.
static func aim(battle: WgBattle, move: WgMove, user: WgBattler) -> WgBattler:
	if move.target in [&"user", &"all_ally", &"user_or_adjacent_ally"]:
		return user
	return _target_of(battle, user)


## The foe `battler` aims at: the other side's first standing on the
## field next to it (a triple's far end out of reach), else its first.
static func _target_of(battle: WgBattle, battler: WgBattler) -> WgBattler:
	var foes := battle.foes_of(battler)
	var near := _BattleTargets.near(battler, foes)
	if not near.is_empty():
		return near[0]
	return foes[0] if not foes.is_empty() else battle.active(1 - battler.side)


## `move`'s weight and choice (`[weight, choice]`), its `index` among
## `battler`'s moves (-1: Struggle), as the reference's. A move on
## several (not `ONE_TARGET`): its mean on all it reaches
## (`spread_weight()`). One whose kind lets it be aimed
## (`choosable_targets()`): at the foes it may reach (none: its own
## side's); at a level that weighs targets (`target`, step 8) each
## weighed, the heaviest aimed at, a tie drawn; below it, one drawn
## first, then weighed on it. Else on whom it hits (`aim()`).
static func _weigh_move(battle: WgBattle, battler: WgBattler, move: WgMove, index: int) -> Array:
	var choice := WgBattleChoice.use(index, 1 - battler.side, 0)
	if move.target not in ONE_TARGET:
		return [spread_weight(battle, move, battler), choice]
	var aims := _aims(battle, battler, move)
	if aims.is_empty():
		return [move_weight(battle, move, battler, aim(battle, move, battler)), choice]
	if aims.size() > 1 and not can(battle, "target", battler):
		aims = [aims[battle.random.randi_range(0, aims.size() - 1)]]
	var weighed: Array[Array] = []
	for other: WgBattler in aims:
		weighed.append([move_weight(battle, move, battler, other), other])
	var best: WgBattler = aims[0] if aims.size() == 1 else _heaviest(battle, weighed)
	choice.target_side = best.side
	choice.target_position = best.position
	var top := -INF
	for each in weighed:
		top = maxf(top, each[0])
	return [top, choice]


## The weight of `move` of `user` on several (not `ONE_TARGET`: Earthquake,
## Heal Bell, Rain Dance), as the reference's: the mean of its weights on
## each it reaches now (`targets()` of `battle_targets.gd`), a partner
## counted as a foe; with none, on whom `aim()` gives.
static func spread_weight(battle: WgBattle, move: WgMove, user: WgBattler) -> float:
	var reached := _BattleTargets.targets(battle, user, move, 1 - user.side, 0)
	if reached.is_empty():
		return move_weight(battle, move, user, aim(battle, move, user))
	var sum := 0.0
	for each in reached:
		sum += move_weight(battle, move, user, each)
	return sum / reached.size()


## Whom `battler`'s AI may aim `move` at: the foes it may be aimed at
## (`choosable_targets()`), else those of its own side; empty in a single
## battle, or for a kind that asks nothing.
static func _aims(battle: WgBattle, battler: WgBattler, move: WgMove) -> Array[WgBattler]:
	var aims := battle.choosable_targets(battler, move)
	var foes := aims.filter(func(other: WgBattler) -> bool: return other.side != battler.side)
	return foes if not foes.is_empty() else aims


## The heaviest of `weighed` (`[weight, what]`), drawn among the ties in
## their order, as the wild AI's draw before (one alone takes no draw).
static func _heaviest(battle: WgBattle, weighed: Array[Array]) -> Variant:
	var best := -INF
	for each in weighed:
		best = maxf(best, each[0])
	var ties: Array = []
	for each in weighed:
		if each[0] == best:
			ties.append(each[1])
	return ties[battle.random.randi_range(0, ties.size() - 1)]
