## The bag in a battle (feature 33, step 4): whether an item can be used
## now, and on what, as the bag's battle mode asks; what an item's use
## reaches for (its item, a move's name, HP restored). Each takes the
## battle; `battle_items.gd` holds the uses themselves.
extends RefCounted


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
			return "" if battle.procedures.has_room() else "wg.bag.no_room"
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


## `battler` gains `amount` HP, at most its most, with its words; the HP
## gained.
static func restore_hp(battle: WgBattle, battler: WgBattler, amount: int) -> int:
	var before := battler.hp
	var after := mini(before + amount, battler.max_hp)
	if after <= before:
		return 0
	var event := WgBattleEvent.of(&"hp", battler)
	event.from = before
	event.to = after
	battler.hp = after
	battle.events.append(event)
	battle.say("wg.battle.hp_restored", {"pokemon": battler.name()}, battler)
	return after - before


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
	var refusal: Callable = use["refusal"]
	return str(refusal.call(battle, battler, item))
