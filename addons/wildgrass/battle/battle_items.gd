## The engine's items in a battle (feature 33, step 4), by kind, as the
## reference's battle effects: each kind's `refusal` (a key, "" if the item
## can be used on that battler) and `use` (true if it did something). They
## act on the battler; `write_back()` takes them to its Pokémon at the end.
## `Wildgrass.battles.add_item_use()` registers them; a game adds its own
## kinds, or replaces these. A held item changes hands by `change_item()`
## (step 6e'''a).
extends RefCounted

const _FocusEnergy := preload("res://addons/wildgrass/battle/effects/focus_energy.gd")
const _Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")
const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _ItemRules := preload("res://addons/wildgrass/party/item_rules.gd")
const _PickupItems := preload("res://addons/wildgrass/battle/pickup_items.gd")

## The refusal of an item that cannot be used on that Pokémon.
const NO_EFFECT := "wg.bag.no_effect"
## The item Honey Gather finds.
const HONEY := &"honey"

## The items of `held_by_species` its species can't be given either (Booster
## Energy, its Paradox Pokémon).
const NEVER_GIVEN: Array[StringName] = [&"booster_energy"]


## `holder` uses its item up (a gem, a sash, a berry: step 6f), or
## `launcher`'s `move` takes it to nothing (Pluck): `change_item()` to
## none, and lost after the battle if it was its own (`kept_item`), as
## the reference's. One given in the battle (Trick) leaves its own kept.
static func use_up(
	battle: WgBattle, holder: WgBattler, launcher: WgBattler = null, move: WgMove = null
) -> void:
	var item := holder.held_item
	change_item(battle, holder, &"", launcher, move)
	if holder.kept_item == item:
		holder.kept_item = &""


## `battler`'s weight in kg as a move reads it: `WgBattler.weight()`, half
## with a Float Stone, 0.1 at least.
static func weight_of(battle: WgBattle, battler: WgBattler, ability_felt := true) -> float:
	var found := battler.weight(ability_felt)
	if battler.active_item(battle) != &"float_stone":
		return found
	return maxf(found / 2.0, 0.1)


## Honey Gather (feature 33, step 6g), as the reference's: as a battle
## ends but in a defeat, each of the player's Pokémon whose own ability is
## Honey Gather, holding nothing after the battle (`kept_item`), draws: below
## half its level in 100, it keeps Honey; an egg draws but finds none.
static func gather_honey(battle: WgBattle) -> void:
	for battler: WgBattler in battle.sides[0]:
		if (
			battler.trainer_index != 0
			or battler.pokemon.ability != &"honey_gather"
			or not battler.kept_item.is_empty()
		):
			continue
		@warning_ignore("integer_division")
		if battle.random.randi_range(0, 99) < battler.level / 2 and not battler.pokemon.is_egg():
			battler.kept_item = HONEY


## Pickup (design 41, batch 41), as the reference's: as a battle is won,
## each of the player's Pokémon whose own ability is Pickup, holding
## nothing after the battle (`kept_item`), draws: below 10 in 100, it
## keeps an item of its place's table (`pickup_items.gd`, or the `battle`
## config's `pickup_items`), the row of its level, the column drawn; an
## egg draws but finds none.
static func pick_up(battle: WgBattle) -> void:
	for battler: WgBattler in battle.sides[0]:
		if (
			battler.trainer_index != 0
			or battler.pokemon.ability != &"pickup"
			or not battler.kept_item.is_empty()
		):
			continue
		if battle.random.randi_range(0, 99) < 10 and not battler.pokemon.is_egg():
			battler.kept_item = picked_up(battle, battler)


## The item `battler` picks up: its place's table, its level's row (a
## tenth of the highest level each, rounded), a column drawn.
static func picked_up(battle: WgBattle, battler: WgBattler) -> StringName:
	var tables: Dictionary = battle.config.pickup_items
	if tables.is_empty():
		tables = _PickupItems.TABLES
	var table: Array = tables.get(_PickupItems.PLACES.get(String(battle.setup.place), "common"), [])
	if table.is_empty():
		return &""
	var highest := 100
	if battler.pokemon.maker != null:
		highest = maxi(battler.pokemon.maker.config().max_level, 1)
	var row := clampi(roundi((battler.level - 1.0) / highest * 10.0), 0, table.size() - 1)
	var roll := battle.random.randi_range(0, 99)
	var column := 0
	while (
		column < _PickupItems.INDEX_LIMITS.size() - 1 and roll >= _PickupItems.INDEX_LIMITS[column]
	):
		column += 1
	var items: Array = table[row]
	return StringName(str(items[mini(column, items.size() - 1)]))


## `battler` eats `berry`: its own rule if its effect has one (the healing
## berries, design 39: `eaten_by_force()`), else its use (as the bag's in
## a battle; Pluck, Persim Berry). One asking for a move (Leppa Berry,
## design 39) restores the PP of the move `berry_move()` picks, at most its
## most: "{pokemon} restored PP to its {move} move using {item}!" (19:917),
## as the reference's. Then, whatever the berry did, `battler`'s effects are told
## it ate it (`on_berry_eaten`: Cheek Pouch); a berry with no use isn't
## eaten, as the reference's.
static func eat(battle: WgBattle, battler: WgBattler, berry: WgItem) -> void:
	var own := _BattleField.item_effect_for(battle, berry.id, battler)
	if own == null or not own.eaten_by_force(battle):
		var use := battle.procedures.item_use_of(berry.kind)
		if use.is_empty():
			return
		if use.get("move", false):
			_restore_pp(battle, battler, berry)
		else:
			var used: Callable = use["use"]
			used.call(battle, battler, berry, -1)
	battler.ate_berry = true
	for effect in battle.each_effects([battler]):
		effect.on_berry_eaten(battle, battler, berry)


## `battler`'s move `berry_move()` picks gets back `berry`'s PP.
static func _restore_pp(battle: WgBattle, battler: WgBattler, berry: WgItem) -> void:
	var index := berry_move(battler)
	if index < 0:
		return
	var slot := battler.moves[index]
	slot.pp = _ItemRules.pp_restored(berry.data, slot)
	var move := _BattleBag.move_name(battle, slot.move)
	var words := {"pokemon": battler.name(), "item": berry.name, "move": move}
	battle.say("wg.battle.berry_pp", words, battler)


## The move a berry asking for one restores, as the reference's: the first
## at 0 PP, else the one with the fewest PP of those missing some, else the
## one with the fewest; -1 with none. The first at 0 PP is the first with
## the fewest of those missing some.
static func berry_move(battler: WgBattler) -> int:
	var best := -1
	for index in battler.moves.size():
		var slot := battler.moves[index]
		if best < 0 or _before(slot, battler.moves[best]):
			best = index
	return best


## True if `slot` comes before `other` for a berry: missing PP first, then
## fewer PP.
static func _before(slot: WgMoveSlot, other: WgMoveSlot) -> bool:
	var missing := slot.pp < slot.max_pp
	if missing != (other.pp < other.max_pp):
		return missing
	return slot.pp < other.pp


## The HP a Rocky Helmet takes from `battler` touching its holder: 1/6 of
## its max HP, at least 1 (step 6f; Magician reads it).
static func helmet_damage(battler: WgBattler) -> int:
	@warning_ignore("integer_division")
	return maxi(battler.max_hp / 6, 1)


## True if `holder`'s item can change hands by `launcher` (Thief, Trick,
## Pluck, Pickpocket; the holder itself giving its own): able to fight,
## holding one, not one the `battle` config's `held_for_good` or
## `held_by_species` keeps on it, nor its own Mega Stone (its form's
## evolution by that `mega` item, step 6fc); a Sticky Hold keeps it from
## any other launcher not breaking the mold (step 6e'''a); a doll
## (Substitute) keeps it from any other, as the reference's.
static func can_lose(battle: WgBattle, holder: WgBattler, launcher: WgBattler) -> bool:
	if not holder.is_alive() or holder.held_item.is_empty():
		return false
	if holder.effect(&"substitute") != null and launcher != holder:
		return false
	var item := String(holder.held_item)
	if (
		item in battle.config.held_for_good
		or item in battle.config.held_by_species.get(String(holder.looks_like().species), [])
		or _own_mega_stone(holder)
	):
		return false
	return (
		holder.ability != &"sticky_hold"
		or launcher == holder
		or _BattleAbilities.breaks_the_mold(battle, launcher, holder)
	)


## True if `battler` can be given `item` by a move or an ability: not one of
## `NEVER_GIVEN` the `battle` config's `held_by_species` keeps on its
## species, as the main games.
static func can_receive(battle: WgBattle, battler: WgBattler, item: StringName) -> bool:
	return not (
		item in NEVER_GIVEN
		and (
			String(item)
			in battle.config.held_by_species.get(String(battler.looks_like().species), [])
		)
	)


## `battler` now holds `item` (&"": none), changed by `launcher`'s `move`
## or by no one, as the reference's `change_item`; the effects of both
## told after (`on_post_item_change`: Unburden). The one way a battle
## changes a held item (step 6e'''a); what its Pokémon keeps after the
## battle (`kept_item`) is the caller's. An item lost is its
## `used_up_item` till it holds one again (design 41, batch 13).
static func change_item(
	battle: WgBattle, battler: WgBattler, item: StringName, launcher: WgBattler, move: WgMove
) -> void:
	if item.is_empty():
		if not battler.held_item.is_empty():
			battler.used_up_item = battler.held_item
	else:
		battler.used_up_item = &""
	battler.held_item = item
	var told: Array[WgBattler] = [battler]
	if launcher != null:
		told.append(launcher)
	for effect in battle.each_effects(told):
		effect.on_post_item_change(battle, battler, item, launcher, move)


## `taker` takes `victim`'s item, by `launcher`'s `move` (Thief, Pickpocket,
## Magician), each change by `change_item()`, as the reference's: the
## player's Pokémon keeps one taken from a wild one after the battle; any
## other goes back to its owner.
static func steal(
	battle: WgBattle, taker: WgBattler, victim: WgBattler, launcher: WgBattler, move: WgMove
) -> void:
	var item := victim.held_item
	change_item(battle, taker, item, launcher, move)
	change_item(battle, victim, &"", launcher, move)
	if battle.setup.kind != &"trainer" and taker.side == 0:
		taker.kept_item = item
		victim.kept_item = &""


## "{pokemon} stole {target}'s {item}!", `user` about to take `target`'s
## item (Thief, Magician), by the two Pokémon's sides as Bind's words.
static func say_stolen(battle: WgBattle, user: WgBattler, target: WgBattler) -> void:
	battle.events.append(
		WgBattleEvent.message(
			stolen_words(user, target),
			{
				"pokemon": user.name(),
				"target": target.name(),
				"item": item_name(battle, target.held_item)
			},
			user
		)
	)


## `say_stolen()`'s key: by the user's side; the player's Pokémon stealing
## a trainer's, `.from_foe`.
static func stolen_words(user: WgBattler, target: WgBattler) -> String:
	var base := "wg.battle.stole"
	if user.side == 0:
		return base + (".from_foe" if target.key(base).ends_with(".foe") else "")
	return user.key(base)


## The name of `id`, for messages: its item's, else the id.
static func item_name(battle: WgBattle, id: StringName) -> String:
	var item := _BattleBag.item_of(battle, id)
	return item.name if item != null else String(id)


## Registers each kind on `battles`.
static func register(battles: WgBattlesService) -> void:
	battles.add_item_use(&"heal", {"refusal": _heal_refusal, "use": _heal})
	battles.add_item_use(&"pp", {"refusal": _pp_refusal, "use": _pp, "move": true})
	battles.add_item_use(&"all_pp", {"refusal": _pp_refusal, "use": _all_pp})
	battles.add_item_use(&"stat_boost", {"refusal": _boost_refusal, "use": _boost, "active": true})
	battles.add_item_use(&"focus", {"refusal": _focus_refusal, "use": _focus, "active": true})
	battles.add_item_use(&"mist", {"refusal": _mist_refusal, "use": _mist, "active": true})


## The item's rule (`item_rules.gd`), or confusion it cures: an item that
## does several (Full Restore) is refused only when it does none. In the
## Nuzlocke mode, a fainted one is not revived.
static func _heal_refusal(battle: WgBattle, battler: WgBattler, item: WgItem) -> String:
	if battle.setup.nuzlocke and not battler.is_alive():
		return NO_EFFECT
	if _ItemRules.helps(item.data, battler.is_alive(), battler.hp, battler.max_hp, battler.status):
		return ""
	var confused := battler.is_alive() and battler.effect(&"confusion") != null
	return "" if confused and &"confusion" in _ItemRules.statuses(item.data) else NO_EFFECT


## Its HP (`hp`, plus `hp_rate` of its most), its statuses and confusion, as
## feature 23's on a Pokémon. Heal Block refuses nothing of it, as the
## reference's. A fainted one whose place stayed empty (a double, none left
## to send) comes back on it, as the reference's.
## Why: The reference's kept: Bulbapedia's and Poképédia's Revive say
## nothing of a place left empty.
static func _heal(battle: WgBattle, battler: WgBattler, item: WgItem, _move: int) -> bool:
	var amount := _ItemRules.hp_healed(item.data, battler.max_hp)
	var statuses := _ItemRules.statuses(item.data)
	var fainted := not battler.is_alive()
	if amount > 0:
		_BattleHealth.heal(battle, battler, amount, "wg.battle.hp_restored", false)
	if fainted and battler.is_alive() and battler.on_field():
		# Its place stayed empty (none left to send): back on it.
		var back := WgBattleEvent.of(&"send_out", battler)
		back.values = {"position": battler.position, "hp": battler.hp}
		battle.events.append(back)
	if not battler.status.is_empty() and battler.status in statuses:
		battle.cure(battler, true)
	var confused := battler.effect(&"confusion")
	if &"confusion" in statuses and confused != null:
		confused.kill()
		battle.say("wg.battle.snapped_out", {"pokemon": battler.name()}, battler)
	_ItemRules.change_friendship(battler.pokemon, item.data)
	return true


static func _pp_refusal(_battle: WgBattle, battler: WgBattler, _item: WgItem) -> String:
	return (
		""
		if battler.moves.any(func(slot: WgMoveSlot) -> bool: return slot.pp < slot.max_pp)
		else NO_EFFECT
	)


## `pp` to the move chosen, at most its most.
static func _pp(battle: WgBattle, battler: WgBattler, item: WgItem, move: int) -> bool:
	if (
		move < 0
		or move >= battler.moves.size()
		or battler.moves[move].pp >= battler.moves[move].max_pp
	):
		return false
	var slot := battler.moves[move]
	slot.pp = _ItemRules.pp_restored(item.data, slot)
	_ItemRules.change_friendship(battler.pokemon, item.data)
	battle.say(
		"wg.use.pp", {"pokemon": battler.name(), "move": _BattleBag.move_name(battle, slot.move)}
	)
	return true


static func _all_pp(battle: WgBattle, battler: WgBattler, item: WgItem, _move: int) -> bool:
	for slot in battler.moves:
		slot.pp = _ItemRules.pp_restored(item.data, slot)
	_ItemRules.change_friendship(battler.pokemon, item.data)
	battle.say("wg.use.pp", {"pokemon": battler.name()})
	return true


## Able to fight, on the field, its stage below +6.
static func _boost_refusal(_battle: WgBattle, battler: WgBattler, item: WgItem) -> String:
	var stat := StringName(str(item.data.get("stat", "")))
	if not battler.is_alive() or not battler.on_field() or not stat in WgBattler.STAGED:
		return NO_EFFECT
	return NO_EFFECT if battler.stages[stat] >= WgBattler.MOST_STAGE else ""


static func _boost(battle: WgBattle, battler: WgBattler, item: WgItem, _move: int) -> bool:
	var changed := _BattleStatuses.change_stage(
		battle, battler, StringName(str(item.data.get("stat", ""))), int(item.data.get("count", 1))
	)
	if changed:
		_ItemRules.change_friendship(battler.pokemon, item.data)
	return changed


## Able to fight, on the field, without Focus Energy.
static func _focus_refusal(_battle: WgBattle, battler: WgBattler, _item: WgItem) -> String:
	return (
		NO_EFFECT
		if (
			not battler.is_alive()
			or not battler.on_field()
			or battler.effect(&"focus_energy") != null
		)
		else ""
	)


static func _focus(battle: WgBattle, battler: WgBattler, item: WgItem, _move: int) -> bool:
	battler.add_effect(_FocusEnergy.new(battle, battler))
	battle.say("wg.battle.pumped", {"pokemon": battler.name(), "item": item.name}, battler)
	_ItemRules.change_friendship(battler.pokemon, item.data)
	return true


## Able to fight, on the field, its side without Mist.
static func _mist_refusal(battle: WgBattle, battler: WgBattler, _item: WgItem) -> String:
	return (
		NO_EFFECT
		if (
			not battler.is_alive()
			or not battler.on_field()
			or _BattleStatuses.side_effect(battle, battler.side, &"mist") != null
		)
		else ""
	)


static func _mist(battle: WgBattle, battler: WgBattler, item: WgItem, _move: int) -> bool:
	_BattleStatuses.add_side_effect(battle, battler.side, _Mist.new(battle, battler.side))
	battle.say("wg.battle.mist" + ("" if battler.side == 0 else ".foe"))
	_ItemRules.change_friendship(battler.pokemon, item.data)
	return true


static func _own_mega_stone(holder: WgBattler) -> bool:
	var form := holder.form_data()
	if form == null:
		return false
	for evolution: Dictionary in form.evolutions:
		for condition: Dictionary in evolution.get("conditions", []):
			if condition.get("type") == "mega" and str(condition.get("value")) == holder.held_item:
				return true
	return false
