## Rotation battles (feature 46), as the main games' fifth generation: a
## single battle where each side's front Pokémon stands on the field and
## two more stand at its back, out but off the field (`WgBattler.ring`).
## Rotating turns the three as a wheel, a free action before the moves,
## the one brought to the front using the move chosen. Each takes the
## battle.
extends RefCounted

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _PrimalWeather := preload("res://addons/wildgrass/battle/abilities/primal_weather.gd")
const _WeatherForm := preload("res://addons/wildgrass/battle/abilities/weather_form.gd")
const _Mimicry := preload("res://addons/wildgrass/battle/abilities/mimicry.gd")
const _SkyDropped := preload("res://addons/wildgrass/battle/effects/sky_dropped.gd")

## Where a Pokémon at the back stands, seen from its trainer.
const LEFT := &"left"
const RIGHT := &"right"
## The words of a rotation, by where the front goes.
const WORDS := "wg.battle.rotate."


## A trainer's battle fought in rotation, as `setup`'s `rotation`: asked
## by `options` (`start_trainer()`'s, the event command's `rotation`) or
## by its trainer, against that trainer alone (`ids`, every trainer named,
## the allies too), `double` and `triple` then off. Beside another,
## unread, said once in `log`.
static func set_up(
	setup: WgBattleSetup, options: Dictionary, ids: Array, log: WgLogService
) -> void:
	var wanted := bool(options.get("rotation", false)) or setup.trainers[0].rotation
	if wanted and ids.size() > 1:
		log.info(&"battle", "rotation unread: the battle has more than one trainer")
		wanted = false
	setup.rotation = wanted
	if wanted:
		setup.double = false
		setup.triple = false


## `side`'s three: the front, then those at its left and its right; null
## where none stands. Out of a rotation battle, the front alone.
static func ring(battle: WgBattle, side: int) -> Array[WgBattler]:
	var found: Array[WgBattler] = [battle.active(side, 0), null, null]
	for battler: WgBattler in battle.sides[side]:
		if battler.ring == LEFT:
			found[1] = battler
		elif battler.ring == RIGHT:
			found[2] = battler
	return found


## The battle starts: the next two of `side` able to fight stand at the
## front's left, then at its right, in party order, out as the front is
## (`came_out`), each foe seen in the Pokédex; those placed. None out of a
## rotation battle. Their abilities on coming in do not act.
static func stand_back(battle: WgBattle, side: int) -> Array[WgBattler]:
	var placed: Array[WgBattler] = []
	if not battle.setup.rotation:
		return placed
	for where: StringName in [LEFT, RIGHT]:
		var next := _BattleTrainer.first_able(battle, side, 0)
		if next == null:
			break
		next.ring = where
		next.came_out = battle.turn
		placed.append(next)
		var pokedex: WgPokedexService = (
			battle.procedures.pokedex if battle.procedures != null else null
		)
		if side == 1 and pokedex != null:
			pokedex.see(next.shown_like().species, next.shown_form())
	return placed


## The Pokémon at the back of `battler` on the `way` side (`left`,
## `right`); null if none.
static func coming(battle: WgBattle, battler: WgBattler, way: StringName) -> WgBattler:
	var three := ring(battle, battler.side)
	if way == LEFT:
		return three[1]
	return three[2] if way == RIGHT else null


## True if `battler` may rotate this turn, bringing the one at its back on
## the `way` side to the front: a rotation battle, `battler` at the front,
## alive, that one standing there, alive. Nothing holds it in: no trap, no
## Mean Look, no Shadow Tag.
static func can_rotate(battle: WgBattle, battler: WgBattler, way: StringName) -> bool:
	if not battle.setup.rotation or battler == null or not battler.is_alive():
		return false
	if battler.position != 0 or not battler.ring.is_empty():
		return false
	var next := coming(battle, battler, way)
	return next != null and next.is_alive()


## The turn's actions with each rotation chosen (`WgBattleChoice.rotate`):
## a `rotate` action of the front, in the switches' place, and the move
## made the one coming's. A rotation that may not happen is left out, the
## move the front's.
static func add_actions(battle: WgBattle, actions: Array[Dictionary]) -> void:
	var added: Array[Dictionary] = []
	for index in actions.size():
		var battler: WgBattler = actions[index]["battler"]
		var choice: WgBattleChoice = actions[index]["choice"]
		if choice.kind != &"move" or choice.rotate.is_empty():
			continue
		if not can_rotate(battle, battler, choice.rotate):
			choice.rotate = &""
			continue
		var turning := WgBattleChoice.new()
		turning.kind = &"rotate"
		turning.rotate = choice.rotate
		added.append(_BattleOrder.action(battle, battler, turning))
		actions[index] = _BattleOrder.action(battle, coming(battle, battler, choice.rotate), choice)
	actions.append_array(added)


## `battler`, at the front, rotates the one on its `way` side in, if it
## still may (`rotate` actions).
static func rotate(battle: WgBattle, battler: WgBattler, way: StringName) -> void:
	if can_rotate(battle, battler, way):
		_turn(battle, battler.side, way)


## Who may take the place of `gone`, fainted or leaving: its trainer's
## bench, in a rotation battle too: those at the back stay there (the
## owner's question 4, design 46; with the bench empty, `fill_fronts()`).
static func replacements(battle: WgBattle, gone: WgBattler) -> Array[WgBattler]:
	return _BattleTrainer.bench(battle, gone)


## At a turn's end, each side's fainted front with no bench left: the one
## at its back on the left, else the one on the right, rotates in, its
## words said, so no turn starts with no Pokémon at the front (the owner's
## question 4, design 46). The fainted one leaves the ring.
static func fill_fronts(battle: WgBattle) -> void:
	if not battle.setup.rotation:
		return
	for side in 2:
		var three := ring(battle, side)
		if three[0] == null or three[0].is_alive():
			continue
		if not replacements(battle, three[0]).is_empty():
			continue
		for each: WgBattler in three.slice(1):
			if each != null and each.is_alive():
				_turn(battle, side, each.ring, true)
				break


## `side`'s three turn, as a wheel: the one on the `way` side comes to the
## front, the front going to the other side ("…rotated to the right!" when
## the left one comes); a `rotate` event of the one coming (`what` the
## way, `values`' `gone` the front before). A fainted front leaves the
## ring; one standing leaves the field (`_leave()`). The one coming fought
## this turn (its experience), meets the foes and has its first turn out
## (`rotated_in`) now, or the next turn when rotating `at_end` of a turn.
static func _turn(battle: WgBattle, side: int, way: StringName, at_end := false) -> void:
	var three := ring(battle, side)
	if three[0] != null and three[0].is_alive():
		_leave(battle, three[0])
	var turned: Array[WgBattler] = [three[1], three[2], three[0]]
	if way == RIGHT:
		turned.assign([three[2], three[0], three[1]])
	var places: Array[StringName] = [&"", LEFT, RIGHT]
	for index in 3:
		var each := turned[index]
		if each == null:
			continue
		each.position = 0 if index == 0 else -1
		each.ring = places[index] if each.is_alive() else &""
	var next := turned[0]
	next.last_battle_turn = battle.turn
	next.rotated_in = battle.turn + (1 if at_end else 0)
	var front_goes := RIGHT if way == LEFT else LEFT
	battle.say(WORDS + front_goes, {"trainer": _trainer_name(battle, next)})
	var event := WgBattleEvent.of(&"rotate", next)
	event.what = way
	event.values = {"gone": three[0]}
	battle.events.append(event)
	battle._meet()
	var own := _BattleField.ability_of(battle, next)
	if own is _WeatherForm:
		(own as _WeatherForm).rotated_in(battle)
	elif own is _Mimicry:
		(own as _Mimicry).rotated_in(battle)


## `front` rotates out, not switching: what it keeps stays (its effects,
## Natural Cure and Regenerator unsaid), but carried up by Sky Drop it is
## let go, unhurt and unsaid; a primal weather of its own passes on or
## ends, as when it switches out.
static func _leave(battle: WgBattle, front: WgBattler) -> void:
	for effect in front.effects:
		if effect is _SkyDropped and not effect.is_dead():
			effect.kill()
			battle.show_reach()
	var own := _BattleField.ability_of(battle, front)
	if own is _PrimalWeather:
		(own as _PrimalWeather).leave(battle)


## The name of `battler`'s trainer: the player's, a foe trainer's; empty
## for a wild one.
static func _trainer_name(battle: WgBattle, battler: WgBattler) -> String:
	if _BattleTrainer.is_player_s(battler):
		return battle.setup.player
	var trainer := _BattleTrainer.trainer_of(battle, battler)
	return trainer.name if trainer != null else ""
