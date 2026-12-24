## Pokémon coming on the field and leaving it in battle: a switch, one
## sent out, one fainting; the player's ones meeting the foes. Each
## takes the battle (`WgBattle`'s `_switch()`, `_send_out()`, `_meet()`,
## `_faint()`).
extends RefCounted

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _BattleGas := preload("res://addons/wildgrass/battle/battle_gas.gd")
const _BattleGo := preload("res://addons/wildgrass/battle/battle_go.gd")
const _BattleTransform := preload("res://addons/wildgrass/battle/battle_transform.gd")
const _BattleIllusion := preload("res://addons/wildgrass/battle/battle_illusion.gd")
const _BatonPass := preload("res://addons/wildgrass/battle/effects/baton_pass.gd")
const _BattleRotation := preload("res://addons/wildgrass/battle/battle_rotation.gd")
const _BattleShift := preload("res://addons/wildgrass/battle/battle_shift.gd")
const _BattleTurnEnd := preload("res://addons/wildgrass/battle/battle_turn_end.gd")


## `gone` leaves the field for `next`, at its place: each called back and
## sent out in its trainer's words, Baton Pass handing over, then the
## field told of the one come.
static func switch(battle: WgBattle, gone: WgBattler, next: WgBattler) -> void:
	if not next.is_alive() or not next.in_ball():
		return
	var position := gone.position
	if _BattleTrainer.is_player_s(gone):
		_BattleGo.come_back(battle, gone)
	else:
		_BattleTrainer.withdrew(battle, gone)
	var passing := _BatonPass.taken(gone)
	battle._recall(gone)
	battle._send_out(next, position)
	if _BattleTrainer.is_player_s(next):
		_BattleGo.say_go(battle, [next])
	else:
		_BattleTrainer.came(battle, next)
	_BatonPass.given(battle, passing, next)
	_BattleField.enter(battle, gone, next)


## Sends out the first of `side` able to fight in each place, a rotation's
## back with them (`WgBattle._send_first()`); those sent.
static func send_first(battle: WgBattle, side: int) -> Array[WgBattler]:
	var sent: Array[WgBattler] = []
	for position in battle.places():
		var next := _BattleTrainer.first_able(battle, side, position)
		if next != null:
			# Placed before any is sent: each sees the others out (Illusion).
			next.position = position
			sent.append(next)
	for next in sent:
		battle._send_out(next, next.position)
	sent.append_array(_BattleRotation.stand_back(battle, side))
	return sent


## The player's answer to what the battle waits for (`WgBattle.replace()`):
## `party_index` comes in place of its fainted Pokémon, or of the one
## leaving in the middle of a turn.
static func replace(battle: WgBattle, party_index: int) -> Array[WgBattleEvent]:
	if battle.offered != null:
		return _BattleTrainer.answer(battle, party_index)
	if battle.reviving:
		return _BattleTurnEnd.revive(battle, party_index)
	var next: WgBattler = (
		battle.sides[0][party_index]
		if party_index >= 0 and party_index < battle.sides[0].size()
		else null
	)
	var gone := battle._leaving if battle._leaving != null else battle._fainted_own()
	if (
		gone == null
		or next == null
		or next.trainer_index != 0
		or not next.is_alive()
		or not next.in_ball()
		or next.pokemon.is_egg()
	):
		return []
	if battle._leaving != null:
		battle._leaving = null
		battle._switch(gone, next)
		_BattleTurnEnd.go_on(battle)
		return battle._take_events()
	var position := gone.position
	gone.position = -1
	battle._send_out(next, position)
	_BattleGo.say_go(battle, [next])
	_BattleField.enter(battle, gone, next)
	battle._switch_as_asked()
	_BattleRotation.fill_fronts(battle)
	if battle._fainted_own() == null:
		_BattleShift.center(battle)
	return battle._take_events()


## `battler` comes on the field at `position`. A foe is seen in the
## Pokédex as it comes: a trainer's each one, an ally's too (step 8).
static func send_out(battle: WgBattle, battler: WgBattler, position: int) -> void:
	battler.position = position
	battler.last_battle_turn = battle.turn
	battler.came_out = battle.turn
	battler.planned_move = null
	_BattleIllusion.take(battle, battler)
	if (
		not _BattleTrainer.is_player_s(battler)
		and battle.procedures != null
		and battle.procedures.pokedex != null
	):
		battle.procedures.pokedex.see(battler.shown_like().species, battler.shown_form())
	var event := WgBattleEvent.of(&"send_out", battler)
	event.values = {"position": position, "hp": battler.hp}
	battle.events.append(event)
	battle._meet()


## Each of the player's Pokémon on the field meets each foe on the field.
static func meet(battle: WgBattle) -> void:
	for own: WgBattler in battle.sides[0]:
		if not own.on_field():
			continue
		for foe: WgBattler in battle.sides[1]:
			if foe.on_field() and not foe in own.met:
				own.met.append(foe)


## `battler` faints: the others' abilities and effects told first, its
## status, type added and effects gone, "fainted" said, its own ability
## told; the player's loses friendship.
static func faint(battle: WgBattle, battler: WgBattler) -> void:
	# The others' abilities first, its allies' then its foes', its effects
	# still on it (Receiver, Soul-Heart).
	for other in battle.allies_of(battler) + battle.foes_of(battler):
		var told := _BattleField.ability_of(battle, other)
		if told != null:
			told.on_battler_fainted(battle, battler)
	for side in 2:
		for other: WgBattler in battle.sides[side]:
			for effect: WgBattleEffect in other.effects.duplicate():
				if not effect.is_dead():
					effect.on_battler_fainted(battle, battler)
	battler.status = &""
	battler.status_count = 0
	battler.status_effect = null
	battler.add_type(&"")
	for effect in battler.effects:
		effect.kill()
	battler.effects.clear()
	battler.hidden = false
	battle.events.append(WgBattleEvent.of(&"faint", battler))
	battle.say("wg.battle.fainted", {"pokemon": battler.name()}, battler)
	var own := _BattleField.ability_of(battle, battler)
	if own != null:
		own.on_battler_fainted(battle, battler)
	_BattleGas.settle(battle)
	_BattleField.tell_weather(battle)
	_BattleTransform.revert(battle, battler)
	if _BattleTrainer.is_player_s(battler):
		# Friendship lost, as the reference's: more to a foe far stronger.
		var acting := battle._acting
		var by := acting if acting != null and acting.side != battler.side else null
		var lost := 1
		if by != null and by.level - battler.level >= 30:
			lost = 5 if battler.pokemon.friendship < 200 else 10
		battler.pokemon.friendship -= lost
