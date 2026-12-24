## The player's choices in a battle (feature 33): a move, a switch, an
## item, a ball thrown, running away; in a double (step 8) one for each of
## the player's Pokémon on the field, the last taken back. Each takes the
## battle.
extends RefCounted

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _Catch := preload("res://addons/wildgrass/battle/battle_catch.gd")
const _BattleExperience := preload("res://addons/wildgrass/battle/battle_experience.gd")
const _BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")
const _BattleRotation := preload("res://addons/wildgrass/battle/battle_rotation.gd")


## `own`'s choice. Running away is tried at once, as the reference's:
## refused, the player chooses again; failed, the player's Pokémon not
## chosen yet do nothing this turn. A switch is refused while an effect
## holds the Pokémon in (Wrap), or to a Pokémon the other one already
## chose. A Shift is refused where it may not be (`WgBattle.can_shift()`).
## A Mega Evolution asked with a move that cannot happen, or with a
## rotation, is left out (step 11). A rotation is refused where it may not
## be (`WgBattle.can_rotate()`); with one, the move is that of the one
## coming (feature 46). A move without PP is refused, or one an effect
## refuses (its words said); with none left, Struggle.
static func choose(battle: WgBattle, own: WgBattler, choice: WgBattleChoice) -> void:
	match choice.kind:
		&"run":
			flee(battle, own)
		&"item":
			_choose_item(battle, own, choice)
		&"shift":
			if battle.can_shift(own):
				battle._choices[own] = choice
		&"switch":
			var next: WgBattler = (
				battle.sides[0][choice.party_index]
				if choice.party_index >= 0 and choice.party_index < battle.sides[0].size()
				else null
			)
			if (
				next == null
				or next.trainer_index != 0
				or not next.is_alive()
				or not next.in_ball()
				or held(battle, own, false)
			):
				return
			if _switching_to(battle, next):
				battle.say("wg.battle.already_chosen", {"pokemon": next.name()})
				return
			battle._choices[own] = choice
		_:
			var user := own
			if not choice.rotate.is_empty():
				if not battle.can_rotate(own, choice.rotate):
					return
				user = _BattleRotation.coming(battle, own, choice.rotate)
			choice.mega = choice.mega and battle.can_mega_evolve(own)
			if battle.usable_moves(user).is_empty():
				choice.move = -1
				battle._choices[own] = choice
			elif (
				choice.move < 0
				or choice.move >= user.moves.size()
				or user.moves[choice.move].pp <= 0
			):
				battle.say("wg.battle.no_pp")
			elif not battle._refusal(user, choice.move).is_empty():
				battle.events.append_array(battle._refusal(user, choice.move))
			else:
				battle._choices[own] = choice


## Takes back the player's last choice this turn: an item chosen goes back
## to the bag. False if none was made.
static func take_back(battle: WgBattle) -> bool:
	if battle._choices.is_empty() or battle._turn_lost:
		return false
	var last: WgBattler = battle._choices.keys().back()
	var choice: WgBattleChoice = battle._choices[last]
	battle._choices.erase(last)
	var item := _BattleBag.item_of(battle, choice.item) if choice.kind == &"item" else null
	if item != null and item.consumed:
		battle.procedures.bag.add(item.id)
	return true


## True if one of the player's Pokémon already chose to switch to `next`.
static func _switching_to(battle: WgBattle, next: WgBattler) -> bool:
	for choice: WgBattleChoice in battle._choices.values():
		if choice.kind == &"switch" and choice.party_index == next.party_index:
			return true
	return false


## The player chose an item: refused, said; else it leaves the bag if used
## up. A ball or a fleeing item acts at once, as running away, the bag's
## last battle item; another waits for its turn, in the items' place.
static func _choose_item(battle: WgBattle, own: WgBattler, choice: WgBattleChoice) -> void:
	var refusal := _BattleBag.item_refusal(battle, choice.item, choice.party_index)
	if not refusal.is_empty():
		var on: WgBattler = (
			battle.sides[0][choice.party_index]
			if choice.party_index >= 0 and choice.party_index < battle.sides[0].size()
			else own
		)
		battle.say(refusal, {"player": battle.setup.player, "pokemon": on.name()})
		return
	var item := _BattleBag.item_of(battle, choice.item)
	if item.consumed:
		battle.procedures.bag.remove(item.id)
	match item.kind:
		&"ball":
			battle.procedures.bag.set_last_battle_item(item.id)
			_throw(battle, item)
		&"fleeing":
			battle.procedures.bag.set_last_battle_item(item.id)
			battle.say("wg.battle.item.fled", {"player": battle.setup.player, "item": item.name})
			_got_away(battle)
		_:
			battle._choices[own] = choice


## A ball thrown at the foe standing: blocked (a trainer's Pokémon, a
## species that cannot be caught, the no-catch flag), its shakes, caught or
## not. Caught: "Gotcha!", the experience, the battle over. Else the foe's
## turn.
static func _throw(battle: WgBattle, ball: WgItem) -> void:
	var target := battle.active(1)
	for foe in battle.fighting():
		if foe.side == 1:
			target = foe
			break
	if target == null:
		return
	var event := WgBattleEvent.of(&"throw", target)
	event.what = ball.id
	var setup := battle.setup
	if (
		(setup.kind == &"trainer" and not bool(ball.data.get("thief", false)))
		or setup.no_catch
		or target.pokemon.catch_rate() <= 0
	):
		event.values = {"shakes": 0, "caught": false, "critical": false, "blocked": true}
		battle.events.append(event)
		battle.say("wg.battle.ball.blocked")
		if not battle.config.blocked_ball_lost and ball.consumed:
			battle.procedures.bag.add(ball.id)
		battle._turn_lost = true
		return
	var thrown := _Catch.throw(battle, target, ball, battle.procedures.catch_rules())
	thrown["blocked"] = false
	event.values = thrown
	event.to = int(thrown["shakes"])
	battle.events.append(event)
	if not bool(thrown["caught"]):
		battle.say("wg.battle.ball.shake_%d" % int(thrown["shakes"]))
		if battle.lost_ball.is_empty() and ball.consumed:
			battle.lost_ball = ball.id
		battle._turn_lost = true
		return
	battle.caught = target
	battle.caught_ball = ball
	# What the battle did to it stays: its HP, its status, its PP.
	target.write_back()
	battle.events.append(WgBattleEvent.of(&"caught", target))
	battle.say("wg.battle.caught", {"pokemon": target.name()})
	_BattleExperience.give_experience(battle)
	_BattleEnd.finish(battle, &"caught")


## Running away, as the reference's: refused in a trainer's battle, when
## not allowed; let through by an effect (Run Away), with no draw; held
## by an effect (Wrap); always with a Ghost; else by speed against the foe
## in the same place, else the first (stages not counted).
static func flee(battle: WgBattle, own: WgBattler) -> void:
	if battle.setup.kind == &"trainer":
		battle.say("wg.battle.no_running")
		return
	if not battle.setup.can_flee:
		battle.say("wg.battle.cannot_escape")
		return
	for effect in battle.each_effects([own]):
		if effect.on_flee_passthrough(battle, own):
			_BattleEnd.finish(battle, &"fled")
			return
	if held(battle, own, true):
		return
	var foe := battle.active(1, own.position)
	if foe == null:
		foe = battle.active(1)
	var fled := battle.rules.ghosts_escape and own.has_type(&"ghost")
	if not fled:
		var config := battle.config
		var speed := own.basis(&"speed")
		var foe_speed := maxi(foe.basis(&"speed") if foe != null else 0, 4)
		@warning_ignore("integer_division")
		fled = (
			speed > foe_speed
			or (
				battle.random.randi_range(0, 255)
				< speed * config.flee_speed / (foe_speed / 4) + config.flee_try * battle.flee_tries
			)
		)
		battle.flee_tries += 1
	if fled:
		_got_away(battle)
	else:
		battle.say("wg.battle.no_escape")
		battle._turn_lost = true


## The player got away: the `escape` sound, "You got away safely!", the
## battle over.
static func _got_away(battle: WgBattle) -> void:
	var sound := WgBattleEvent.of(&"sound", null)
	sound.what = &"escape"
	battle.events.append(sound)
	battle.say("wg.battle.got_away")
	_BattleEnd.finish(battle, &"fled")


## True if an effect of a battler on the field keeps `battler` from
## running away (`running`) or switching out (Wrap, Mean Look, a foe's
## Arena Trap), its words said; the player then chooses again. A Ghost is
## never held (the `rules` config's `ghosts_escape`), as the main games', nor
## one switching out holding one of the `battle` config's
## `free_switch_items` (Shed Shell).
static func held(battle: WgBattle, battler: WgBattler, running: bool) -> bool:
	if battle.rules.ghosts_escape and battler.has_type(&"ghost"):
		return false
	if free_to_switch(battle, battler, running):
		return false
	for effect in battle.each_effects(battle.fighting()):
		if effect.escape_refusal(battle, battler, running):
			return true
	return false


## True if `battler`, switching out (not `running`), holds one of the
## `battle` config's `free_switch_items` (Shed Shell): nothing holds it in.
static func free_to_switch(battle: WgBattle, battler: WgBattler, running: bool) -> bool:
	return not running and String(battler.active_item(battle)) in battle.config.free_switch_items
