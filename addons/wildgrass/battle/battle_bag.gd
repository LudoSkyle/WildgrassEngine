## The bag in a battle (feature 33, step 4): whether an item can be used
## now, and on what, as the bag's battle mode asks; what an item's use
## reaches for (its item, a move's name, HP restored). Each takes the
## battle; `battle_items.gd` holds the uses themselves.
extends RefCounted

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")


## Why the bag's item `id` cannot be used now: a key, "" if it can.
## `party_index`: on that Pokémon of the player's (-1: not chosen yet, or a
## ball). The bag's battle mode says it and stays open; the party screen
## shows it as "Not able".
static func item_refusal(battle: WgBattle, id: StringName, party_index := -1) -> String:
	var item := item_of(battle, id)
	var bag := battle.procedures.bag
	if item == null or not item.battle_usable or bag == null or not bag.has(id):
		return "wg.bag.not_now"
	match item.kind:
		&"ball":
			return _ball_refusal(battle)
		&"fleeing":
			return (
				"wg.bag.not_now"
				if battle.setup.kind == &"trainer" or not battle.setup.can_flee
				else ""
			)
	var use := battle.procedures.item_use_of(item.kind)
	if use.is_empty():
		return "wg.bag.not_now"
	return "" if party_index < 0 else _refusal_on(battle, use, item, party_index)


## Why a ball cannot be thrown now: the Nuzlocke mode's zone locked; no
## room for the Pokémon; in a double (step 8), two foes standing, or the
## player's other Pokémon already chose this turn (Studio's 20:50 and
## 20:53); the foe out of sight (Fly, Dig).
static func _ball_refusal(battle: WgBattle) -> String:
	if battle.setup.catch_locked:
		return "wg.bag.catch_locked"
	if not battle.procedures.has_room():
		return "wg.bag.no_room"
	var foes := battle.fighting().filter(func(foe: WgBattler) -> bool: return foe.side == 1)
	if foes.size() > 1:
		return "wg.bag.two_foes"
	if not battle._choices.is_empty():
		return "wg.bag.not_focused"
	var foe: WgBattler = foes[0] if not foes.is_empty() else battle.active(1)
	return "wg.bag.out_of_sight" if foe != null and foe.effect(&"out_of_reach") != null else ""


## What the item `id` is used on: `none` (a ball, a fleeing item: at once),
## `active` (the player's Pokémon on the field, an X item) or `party` (the
## Pokémon the party screen gives).
static func item_target(battle: WgBattle, id: StringName) -> StringName:
	var item := item_of(battle, id)
	if item == null or item.kind in [&"ball", &"fleeing"]:
		return &"none"
	return (
		&"active"
		if bool(battle.procedures.item_use_of(item.kind).get("active", false))
		else &"party"
	)


## The item `id` asks a move of the Pokémon chosen first (an Ether).
static func item_asks_move(battle: WgBattle, id: StringName) -> bool:
	var item := item_of(battle, id)
	return item != null and bool(battle.procedures.item_use_of(item.kind).get("move", false))


## The item `id`, or null if the game has none.
static func item_of(battle: WgBattle, id: StringName) -> WgItem:
	var bag := battle.procedures.bag
	return bag.item(id) if bag != null and not id.is_empty() else null


## The name of the move `id`, for messages.
static func move_name(battle: WgBattle, id: StringName) -> String:
	var move: WgMove = (
		battle.moves.find(id) if battle.moves != null and battle.moves.has(id) else null
	)
	return move.name if move != null else String(id)


## The refusal of the use `use` of `item` on the player's Pokémon
## `party_index`: none there, or an egg, is no effect.
static func _refusal_on(
	battle: WgBattle, use: Dictionary, item: WgItem, party_index: int
) -> String:
	if party_index >= battle.sides[0].size():
		return "wg.bag.no_effect"
	var battler: WgBattler = battle.sides[0][party_index]
	if battler.pokemon.is_egg():
		return "wg.bag.no_effect"
	return refusal_of(battle, use, item, battler)


## Why `item`, of the use `use`, cannot be used on `battler`, "" if it can:
## under Embargo, "{pokemon} can't use items anymore!" (19:727), as the
## reference's; else its use's refusal. Asked of the player's choice and
## of the AI's.
## Why: Better than the reference: its AI still uses a healing item on a
## Pokémon under Embargo; the main games let no trainer use an item on it.
static func refusal_of(
	battle: WgBattle, use: Dictionary, item: WgItem, battler: WgBattler
) -> String:
	if battler.effect(&"embargo") != null:
		return "wg.battle.embargo"
	var refusal: Callable = use["refusal"]
	return str(refusal.call(battle, battler, item))


## "{player} used {item}.", then its kind's use on the Pokémon chosen. One
## that can no longer do anything: "But it had no effect!", the item back in
## the bag, as the reference's Dire Hit. The player's is its bag's last
## battle item.
static func use_item(battle: WgBattle, user: WgBattler, choice: WgBattleChoice) -> void:
	var item := item_of(battle, choice.item)
	var target: WgBattler = (
		battle.sides[user.side][choice.party_index]
		if choice.party_index >= 0 and choice.party_index < battle.sides[user.side].size()
		else null
	)
	_BattleTrainer.used_item(battle, user, item.name if item != null else String(choice.item))
	if item != null and battle.procedures.bag != null and _BattleTrainer.is_player_s(user):
		battle.procedures.bag.set_last_battle_item(item.id)
	var use := battle.procedures.item_use_of(item.kind) if item != null else {}
	var worked := false
	if target != null and not use.is_empty():
		var refusal: Callable = use["refusal"]
		var used: Callable = use["use"]
		worked = (
			str(refusal.call(battle, target, item)).is_empty()
			and bool(used.call(battle, target, item, choice.move))
		)
	if not worked:
		battle.say("wg.battle.item.no_effect")
		if (
			item != null
			and item.consumed
			and battle.procedures.bag != null
			and _BattleTrainer.is_player_s(user)
		):
			battle.procedures.bag.add(item.id)
