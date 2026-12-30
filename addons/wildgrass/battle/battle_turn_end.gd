## A battle turn's end (`WgBattle._end_turn()`) and the switches an action
## asked for (`WgBattle._switch_as_asked()`: Emergency Exit, Eject Button,
## Roar). Each takes the battle.
extends RefCounted

const _BattleRevive := preload("res://addons/wildgrass/battle/battle_revive.gd")
const _BattleExperience := preload("res://addons/wildgrass/battle/battle_experience.gd")
const _BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const _BattleShift := preload("res://addons/wildgrass/battle/battle_shift.gd")
const _BattleRotation := preload("res://addons/wildgrass/battle/battle_rotation.gd")
const _Commander := preload("res://addons/wildgrass/battle/abilities/commander.gd")
const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const _BatonPass := preload("res://addons/wildgrass/battle/effects/baton_pass.gd")


## The end of turn: each effect's event, in the reference's order, those on
## the field by speed (a tie drawn); the battle is judged once they all
## acted, as the reference's: the player's last Pokémon and the foe's both
## fainted, it is lost, whichever fainted first. Then the foes they knocked
## out give their experience together, as the reference's; then every
## counter goes down; then the foe's fainted Pokémon are replaced, place by
## place.
static func end_turn(battle: WgBattle) -> void:
	var weather := battle.weather as _Weather
	var own := weather.own if weather != null else null
	for effect in battle.each_effects(battle.fighting()):
		if effect.holder != null and not effect.holder.is_alive():
			continue
		# A game's weather that has just ended does no more.
		if effect == own and own.is_dead():
			continue
		effect.on_end_turn_event(battle)
	_BattleEnd.check_over(battle, false)
	if battle.is_over():
		return
	_BattleExperience.give_experience(battle)
	_BattleField.count_down(battle)
	battle.scripted(&"on_turn_end")
	for side: int in [1, 0]:
		for position in battle.places():
			var gone := battle.active(side, position)
			if gone == null or gone.is_alive() or _BattleTrainer.is_player_s(gone):
				continue
			var next := _BattleAi.replacement(battle, gone)
			# Never asked in a double, so never for an ally's.
			if next != null and _BattleTrainer.asks_switch(battle):
				battle.offered = next
			elif next != null:
				_BattleTrainer.send_next(battle, gone, next)
	_BattleRotation.fill_fronts(battle)
	# Who is to leave (Emergency Exit), but not if fainted since.
	var standing := func(asked: Dictionary) -> bool: return (asked["who"] as WgBattler).is_alive()
	battle.switch_requests.assign(battle.switch_requests.filter(standing))
	battle._switch_as_asked()
	battle._mid_turn = false
	_BattleShift.end_turn(battle, battle._fainted_own() != null or battle._leaving != null)
	_BattleEnd.check_over(battle)


## Makes the switches the action just played asked for; true if the turn
## waits for the player's choice (its Pokémon leaving), the requests left
## kept for after it (two Eject Buttons on one move).
static func switch_as_asked(battle: WgBattle) -> bool:
	while not battle.switch_requests.is_empty() and not battle.is_over():
		var request: Dictionary = battle.switch_requests.pop_front()
		var who: WgBattler = request["who"]
		if request.get("away", false):
			_BattleEnd.finish(battle, &"blown_away")
			break
		if request.get("revive", false):
			if _BattleRevive.wait(battle, who):
				return true
			continue
		var bench := _BattleTrainer.bench(battle, who)
		if bench.is_empty() or _Commander.bound(who):
			continue
		if _BattleTrainer.is_player_s(who) and not request.get("dragged", false):
			battle._leaving = who
			return true
		var next: WgBattler = (
			_BattleAi.replacement(battle, who)
			if (
				not request.get("dragged", false) and _BattleTrainer.trainer_of(battle, who) != null
			)
			else bench[battle.random.randi_range(0, bench.size() - 1)]
		)
		var position := who.position
		var passing := _BatonPass.taken(who)
		battle._recall(who)
		battle._send_out(next, position)
		if request.get("dragged", false):
			battle.say("wg.battle.dragged_out", {"pokemon": next.name()}, next)
		_BatonPass.given(battle, passing, next)
		_BattleField.enter(battle, who, next)
	battle.switch_requests.clear()
	return false


## The turn goes on, the player's choice in its middle made.
static func go_on(battle: WgBattle) -> void:
	if not battle._switch_as_asked() and battle._mid_turn:
		battle._play_actions(battle._rest)


## The player revives its Pokémon `index`, then the turn goes on; nothing
## for one that is not fainted.
static func revive(battle: WgBattle, index: int) -> Array[WgBattleEvent]:
	if _BattleRevive.answer(battle, index):
		go_on(battle)
	return battle._take_events()
