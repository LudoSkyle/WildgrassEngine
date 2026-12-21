## A trainer's battle in the logic (feature 33, step 7), as the
## reference's: the trainer's words as it starts, as it sends a Pokémon
## out or withdraws one, as it uses an item, as it ends, and the money
## won. A battle with no trainer in its setup (a wild one, or one a test
## makes) says a wild Pokémon's words. Two trainers (step 8) each send
## their own, use their own bag, and are beaten together. Each takes the
## battle.
extends RefCounted

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const _BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")

## The words of the coins Pay Day scattered, picked up after a wild battle.
const PICKED_UP := "wg.battle.pay_day.picked_up"


## True in a trainer's battle: its setup has the foe's trainers.
static func has_trainer(battle: WgBattle) -> bool:
	return not battle.setup.trainers.is_empty()


## The trainer of `battler`: a foe's, the one its `trainer_index` says
## (two trainers, step 8); on the player's side, its ally's (step 8); null
## for the player's own and in a wild battle.
static func trainer_of(battle: WgBattle, battler: WgBattler) -> WgTrainer:
	if battler != null and battler.side == 0:
		var allies := battle.setup.allies
		var at := battler.trainer_index - 1
		return allies[at] if at >= 0 and at < allies.size() else null
	var trainers := battle.setup.trainers
	if battler == null or trainers.is_empty():
		return null
	return trainers[clampi(battler.trainer_index, 0, trainers.size() - 1)]


## True if `battler` is one of the player's own Pokémon: not the ally's
## (step 8), not a foe.
static func is_player_s(battler: WgBattler) -> bool:
	return battler.side == 0 and battler.trainer_index == 0


## The items `battler`'s trainer may still use (step 7b): its bag in the
## setup's `trainer_bags`, an ally's in `ally_bags`; none, an empty one.
static func bag_of(battle: WgBattle, battler: WgBattler) -> Dictionary:
	if battler != null and battler.side == 0:
		var bags := battle.setup.ally_bags
		var at := battler.trainer_index - 1
		return bags[at] if at >= 0 and at < bags.size() else {}
	var bags := battle.setup.trainer_bags
	var index := battler.trainer_index if battler != null else 0
	return bags[index] if index < bags.size() else {}


## True if one of `battler`'s trainer's can come in its place and no
## rampage of its own holds it (Outrage): Red Card's and Eject Button's
## test, as the reference's.
static func replaceable(battle: WgBattle, battler: WgBattler) -> bool:
	if battler.effect(&"forced_move") != null:
		return false
	return not bench(battle, battler).is_empty()


## Those of `battler`'s side that could come in its place: of its trainer
## (two trainers each send their own, step 8), alive, in its ball (not at
## a rotation battle's back, feature 46), not an egg, in party order.
static func bench(battle: WgBattle, battler: WgBattler) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for other: WgBattler in battle.sides[battler.side]:
		if (
			other.trainer_index == battler.trainer_index
			and other.is_alive()
			and other.in_ball()
			and not other.pokemon.is_egg()
		):
			found.append(other)
	return found


## The first of `side` able to fight, not out, of the trainer whose place
## is `position` (`owner_of()`); null with none.
static func first_able(battle: WgBattle, side: int, position: int) -> WgBattler:
	var owner := owner_of(battle, side, position)
	for battler: WgBattler in battle.sides[side]:
		if (
			battler.trainer_index == owner
			and battler.is_alive()
			and battler.in_ball()
			and not battler.pokemon.is_egg()
		):
			return battler
	return null


## The trainer whose Pokémon stands at `position` of `side`, as the
## reference deals its places: each trainer's Pokémon in turn, by party
## order (two trainers in a double, one place each; a triple beside an
## ally, the player's at the ends, the ally's in the middle); the first
## with none.
static func owner_of(battle: WgBattle, side: int, position: int) -> int:
	var parties: Dictionary[int, int] = {}
	for battler: WgBattler in battle.sides[side]:
		parties[battler.trainer_index] = parties.get(battler.trainer_index, 0) + 1
	var dealt: Array[int] = []
	for round: int in parties.values().max() if not parties.is_empty() else 0:
		for index: int in parties:
			if round < parties[index]:
				dealt.append(index)
	return dealt[position] if position < dealt.size() else 0


## Before its first Pokémon comes: its picture in, "You are challenged by
## {title} {name}!", the battle's script's `before_sending` (step 11), its
## picture out; two trainers (step 8), "You are challenged by {title}
## {name} and {other_title} {other_name}!"; three, "You are challenged by
## {title} {name}, {other_title} {other_name} and {third_title}
## {third_name}!". A wild battle: the script's `before_sending` only.
static func challenge(battle: WgBattle) -> void:
	if not has_trainer(battle):
		battle.scripted(&"before_sending")
		return
	_picture(battle, &"in")
	battle.say(_many("wg.battle.trainer.challenge", battle), _all(battle))
	battle.scripted(&"before_sending")
	_picture(battle, &"out")


## The foe `battler` came: the trainer sent it out, else a wild Pokémon
## appeared, as the battle starts or in place of one of a horde.
static func came(battle: WgBattle, battler: WgBattler) -> void:
	var trainer := trainer_of(battle, battler)
	if trainer != null:
		var values := _who(trainer)
		values["pokemon"] = battler.name()
		battle.say("wg.battle.trainer.sent_out", values)
	else:
		battle.say("wg.wild.appeared", {"name": _species(battler)})


## The foes `sent` came as the battle starts, as the reference's: wild,
## one alone as `came()`, two or three in one line ("A wild {name} and
## {other} appeared!"); a trainer's, one line each, its own in it: one as
## `came()`, two or three, "{title} {name} sent out {pokemon} and
## {other}!" (step 8), one line under the other.
static func came_all(battle: WgBattle, sent: Array[WgBattler]) -> void:
	if not has_trainer(battle):
		if sent.size() == 1:
			came(battle, sent[0])
			return
		var names: Array[String] = []
		for each in sent:
			names.append(_species(each))
		var wild := ["wg.wild.appeared.two", "wg.wild.appeared.three"]
		battle.say(wild[mini(sent.size(), 3) - 2], _listed(names, "name"))
		return
	var line := 0
	for index in battle.setup.trainers.size():
		var own := sent.filter(func(each: WgBattler) -> bool: return each.trainer_index == index)
		if own.is_empty():
			continue
		var names: Array[String] = []
		for each: WgBattler in own:
			names.append(each.name())
		var values := _who(trainer_of(battle, own[0]))
		values.merge(_listed(names, "pokemon"))
		var said := [
			"wg.battle.trainer.sent_out",
			"wg.battle.trainer.sent_out.two",
			"wg.battle.trainer.sent_out.three"
		]
		battle.say(said[mini(own.size(), 3) - 1], values)
		_joined(battle, line)
		line += 1


## The words' values of `names`: the first `first`, then `other` and
## `third`.
static func _listed(names: Array[String], first: String) -> Dictionary:
	var values := {first: names[0]}
	for index in range(1, mini(names.size(), 3)):
		values[["", "other", "third"][index]] = names[index]
	return values


## The name of `battler`'s species.
static func _species(battler: WgBattler) -> String:
	var shown := battler.shown_like()
	var species := shown.species_data()
	return species.name if species != null else String(shown.species)


## The player's side `sent` came as the battle starts beside an ally (step
## 8): "{player} sent out {pokemon}!" for the player's own, the ally's
## as `came()`, one under the other, as the reference's.
static func came_beside(battle: WgBattle, sent: Array[WgBattler]) -> void:
	for index in sent.size():
		var each := sent[index]
		if is_player_s(each):
			var values := {"player": battle.setup.player, "pokemon": each.name()}
			battle.say("wg.battle.player.sent_out", values)
		else:
			came(battle, each)
		_joined(battle, index)


## The message just said, the `index`-th of lines said together, shown
## under the one before (step 8); the first opens its box.
static func _joined(battle: WgBattle, index: int) -> void:
	if index > 0:
		battle.events[-1].what = &"joined"


## Whether the player is asked "Switch?" before the trainer sends its next
## Pokémon, as the reference's: a trainer's battle, the setup's
## `offers_switch` (the `battle_style` option), the player's Pokémon alive
## and another able to come; never in a double (step 8), nor in a rotation
## battle (feature 46: its style is always Set).
static func asks_switch(battle: WgBattle) -> bool:
	var own := battle.active(0)
	if (
		not has_trainer(battle)
		or battle.places() > 1
		or battle.setup.rotation
		or not battle.setup.offers_switch
		or own == null
		or not own.is_alive()
	):
		return false
	return battle.sides[0].any(
		func(other: WgBattler) -> bool:
			return other.is_alive() and other.in_ball() and not other.pokemon.is_egg()
	)


## The trainer sends `next` in place of its fainted `foe`, saying so.
## Knocked out as it comes in (Spikes), it has given its experience
## (`enter()`) and another comes, as the main games.
static func send_next(battle: WgBattle, foe: WgBattler, next: WgBattler) -> void:
	var position := foe.position
	foe.position = -1
	battle._send_out(next, position)
	came(battle, next)
	_BattleField.enter(battle, foe, next)
	if next.is_alive():
		return
	var again := _BattleAi.replacement(battle, next)
	if again != null:
		send_next(battle, next, again)


## The player's answer to "Switch?": the party's Pokémon at `index` comes
## in place of theirs first, -1 none; then the trainer's. A Pokémon that
## cannot come: nothing, the question still asked.
static func answer(battle: WgBattle, index: int) -> Array[WgBattleEvent]:
	var own: Array = battle.sides[0]
	var next: WgBattler = own[index] if index >= 0 and index < own.size() else null
	if (
		index != -1
		and (next == null or not next.is_alive() or not next.in_ball() or next.pokemon.is_egg())
	):
		return []
	var coming := battle.offered
	battle.offered = null
	if next != null:
		battle._switch(battle.active(0), next)
	send_next(battle, battle.active(1), coming)
	battle._switch_as_asked()
	_BattleEnd.check_over(battle)
	return battle._take_events()


## The trainer withdrew the foe `battler` to send another: "{title} {name}
## withdrew {pokemon}!". Without a trainer, nothing is said.
static func withdrew(battle: WgBattle, battler: WgBattler) -> void:
	var trainer := trainer_of(battle, battler)
	if trainer != null:
		var values := _who(trainer)
		values["pokemon"] = battler.name()
		battle.say("wg.battle.trainer.withdrew", values)


## `user`'s side used the item named `item`: "{player} used {item}.", the
## player's name, or its trainer's (its name alone, as the reference).
static func used_item(battle: WgBattle, user: WgBattler, item: String) -> void:
	var trainer := trainer_of(battle, user)
	var player := trainer.name if trainer != null else battle.setup.player
	battle.say("wg.battle.item.used", {"player": player, "item": item})


## The battle ended `how`. Won: its picture back, "You defeated {title}
## {name}!" (two trainers, step 8: "You beat {title} {name} and
## {other_title} {other_name}!"; three, "You defeated {title} {name}!"
## for each, one under the other), each one's `won_text`, the money won
## (`battle.prize`) and its words. Lost: its picture back, each one's
## `lost_text` (the screen then says what the player loses). Its picture
## comes back once its Pokémon still out are called back, unsaid. With no
## trainer, the coins Pay Day scattered (`battle.coins`), if any.
static func finish(battle: WgBattle, how: StringName) -> void:
	if not has_trainer(battle):
		_pick_up(battle, how)
		return
	var values := _all(battle)
	values["player"] = battle.setup.player
	_call_back(battle)
	_picture(battle, &"back")
	if how == &"won" and battle.setup.trainers.size() > 2:
		for index in battle.setup.trainers.size():
			battle.say("wg.battle.trainer.defeated", _who(battle.setup.trainers[index]))
			_joined(battle, index)
	elif how == &"won":
		battle.say(_many("wg.battle.trainer.defeated", battle), values)
	for trainer in battle.setup.trainers:
		var text := trainer.won_text if how == &"won" else trainer.lost_text
		if how in [&"won", &"lost"] and not text.is_empty():
			var own := _who(trainer)
			own["player"] = battle.setup.player
			battle.say(text, own)
	if how == &"won":
		battle.prize = prize(battle)
		if battle.prize > 0:
			values["money"] = battle.prize
			battle.say("wg.battle.trainer.prize", values)


## The money won, as the reference's: for each place of the foe's side,
## its trainer's `money` times the level of its Pokémon last there (a
## single battle's one, a double's two, step 8), and the coins Pay Day
## scattered; all times `times()`.
static func prize(battle: WgBattle) -> int:
	var money := battle.coins
	for position in battle.places():
		var last := battle.active(1, position)
		var trainer := trainer_of(battle, last)
		if trainer != null:
			money += trainer.money * last.level
	return money * times(battle)


## How many times a trainer's money won is paid, as the reference's: twice
## if `doubled()`, twice again if Happy Hour is on the field, whoever used
## it.
static func times(battle: WgBattle) -> int:
	var many := 2 if doubled(battle) else 1
	for effect: WgBattleEffect in battle.field_effects:
		if effect.name == &"happy_hour":
			return many * 2
	return many


## True if one of the player's Pokémon that met a foe holds one of the
## `battle` config's `prize_items` (the Amulet Coin): the money won is
## twice as much.
static func doubled(battle: WgBattle) -> bool:
	for own: WgBattler in battle.sides[0]:
		if not own.met.is_empty() and String(own.held_item) in battle.config.prize_items:
			return true
	return false


## A wild battle won, its foe fled or caught: the coins Pay Day scattered,
## after the experience, "{player} picked up ${money}!" (18:61), paid as
## the money won (`battle.prize`). Twice as much if `doubled()`, as the
## main games; the reference's are never doubled. Happy Hour doubles them
## not, as the reference's. Run from, lost, or roared away: none, as the
## reference's.
static func _pick_up(battle: WgBattle, how: StringName) -> void:
	if battle.coins <= 0 or how not in [&"won", &"foe_fled", &"caught"]:
		return
	battle.prize = battle.coins * 2 if doubled(battle) else battle.coins
	battle.say(PICKED_UP, {"player": battle.setup.player, "money": battle.prize})


## Before the trainer's picture comes back, each of its Pokémon still out
## goes back, a `recall` event each: every place of its side, in order,
## and in a rotation battle its front then the two at its back; none
## fainted. The player's stay out (the owner's choice): the trainer comes
## back beside them, never over its own. Only shown: the battle is over.
static func _call_back(battle: WgBattle) -> void:
	var out: Array[WgBattler] = []
	if battle.setup.rotation:
		out = battle.ring(1)
	else:
		for position in battle.places():
			out.append(battle.active(1, position))
	for battler in out:
		if battler != null and battler.is_alive():
			battle.events.append(WgBattleEvent.of(&"recall", battler))


static func _picture(battle: WgBattle, what: StringName) -> void:
	var event := WgBattleEvent.of(&"trainer", null)
	event.what = what
	battle.events.append(event)


static func _who(trainer: WgTrainer) -> Dictionary:
	return {"title": trainer.title, "name": trainer.name}


## The words' values of the battle's trainers: the first's `title`,
## `name`; the second's `other_title`, `other_name`; the third's
## `third_title`, `third_name`.
static func _all(battle: WgBattle) -> Dictionary:
	var trainers := battle.setup.trainers
	var values := _who(trainers[0])
	for index in range(1, mini(trainers.size(), 3)):
		var which: String = ["", "other", "third"][index]
		values[which + "_title"] = trainers[index].title
		values[which + "_name"] = trainers[index].name
	return values


## `key`, its `.two` with two trainers, its `.three` with three.
static func _many(key: String, battle: WgBattle) -> String:
	return key + ["", "", ".two", ".three"][mini(battle.setup.trainers.size(), 3)]
