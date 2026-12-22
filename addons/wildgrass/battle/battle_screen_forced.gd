## A battle ended at once on its screen, as asked by the debug tools: won,
## lost, fled or caught, its words played, then its end as any other's.
## Takes the screen; it holds nothing.
extends RefCounted

const _BattleChoosing := preload("res://addons/wildgrass/battle/battle_choosing.gd")
const _BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")

## When the screen waits for the player's choice.
const CHOOSING: Array[StringName] = [&"menu", &"moves", &"targets"]


## Ends `screen`'s battle as `how` (`won`, `lost`, `fled`, `caught`), from
## the player's choice: now, or the next one if its turn is playing or
## another screen shows. Won: the trainers' words and money, no
## experience. Caught: the first foe standing, by a ball that never fails;
## the buzzer, and the battle goes on, where no ball may (`can_catch()`).
## False if it did not end it.
static func end(screen: WgBattleScreen, how: StringName) -> bool:
	var battle := screen.battle
	while not (screen.is_freed() or battle.is_over() or screen.phase in CHOOSING):
		await screen._await(screen.ticked, 0.0)
	if screen.is_freed() or battle.is_over():
		return false
	if how == &"caught" and not can_catch(battle):
		screen._sound(&"buzzer")
		return false
	screen.phase = &"playing"
	for shown: NodePath in [screen.menu, screen.moves_panel, screen.targets_panel, screen.prompt]:
		screen._node(shown).visible = false
	match how:
		&"caught":
			_BattleChoosing._throw(battle, _sure_ball())
		&"fled":
			_BattleChoosing._got_away(battle)
		_:
			_BattleEnd.finish(battle, how)
	await screen._play(battle._take_events())
	# Lets go of the choice asked: the battle is over.
	screen.picked.emit(-1)
	return true


## True if a ball may catch the foe: a wild one a ball can catch, with room
## for it.
static func can_catch(battle: WgBattle) -> bool:
	if battle.setup.kind == &"trainer" or battle.setup.no_catch or not battle.procedures.has_room():
		return false
	return battle.fighting().any(
		func(foe: WgBattler) -> bool: return foe.side == 1 and foe.pokemon.catch_rate() > 0
	)


## A Poké Ball that always catches, not taken from the bag.
static func _sure_ball() -> WgItem:
	var ball := WgItem.new()
	ball.id = &"poke_ball"
	ball.kind = &"ball"
	ball.consumed = false
	ball.data = {"always": true}
	return ball
