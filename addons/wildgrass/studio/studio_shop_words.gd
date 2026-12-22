# gdlint: disable=max-public-methods
# Studio's shops' API: each public method is a word Studio's scripts call.
## Studio's shops as its scripts open and stock them (feature 34): the
## interpreter's commands (`open_shop`, `pokemon_shop_open`, the limited
## shops') and `PFM.game_state.shop`'s, on `Wildgrass.shops`. A script
## writes them after `shop.`: `await shop.open_shop([&"potion"])`. Each
## opening waits until the screen closes, then writes `TMP1` as the
## reference's. The Studio layer's; nothing of the engine depends on it.
extends RefCounted

const _StudioBag := preload("res://addons/wildgrass/studio/studio_bag.gd")

## Studio's variable `TMP1`, which a shop's leaving writes.
const TMP1 := &"variable_26"
## `TMP1` when the shop showed nothing.
const NOTHING := -1
## `TMP1` when the shop closed itself, everything bought.
const SOLD_OUT := 3

var _context: WgScriptContext
var _events: WgEventsService
var _hash_options: Callable
var _bag: _StudioBag


## `hash_options` turns Studio's hash of a Pokémon into the maker's options.
func _init(context: WgScriptContext, events: WgEventsService, hash_options: Callable) -> void:
	_context = context
	_events = events
	_hash_options = hash_options
	_bag = _StudioBag.new(events.bag, events.items)


## Opens the shop of `goods` (items, by symbol or Studio's number, or a
## limited shop's symbol) at `prices` (item -> price, over the items' own),
## Studio's background unless `{"show_background": false}`, and waits.
## Then `TMP1`: -1 if it showed nothing, the items bought (0, 1, 2 for two
## or more), 3 if it closed sold out.
func open_shop(goods: Variant, prices := {}, options := {}) -> void:
	var counted := {}
	for id: Variant in prices:
		counted[_bag.item_id(id)] = prices[id]
	var shown: Variant = goods
	if goods is Array:
		shown = (goods as Array).map(func(id: Variant) -> StringName: return _bag.item_id(id))
	await _leave(_shops().open(shown, {"prices": counted, "background": _background(options)}))


## Makes the limited shop `shop` of `items` (`quantities` each, 1 if none
## given), or adds to it; `{"shop_rewrite": true}` empties it first.
func add_limited_shop(shop: StringName, items := [], quantities := [], options := {}) -> void:
	_shops().stock(shop, _counts(items, quantities), _option(options, "shop_rewrite"))


## Adds `items` (`quantities` each, 1 if none given) to the limited shop
## `shop`, made if it is not.
func add_items_to_limited_shop(shop: StringName, items := [], quantities := []) -> void:
	_shops().stock(shop, _counts(items, quantities))


## Takes `quantities` of `items` out of the limited shop `shop`; all of an
## item with no quantity given.
func remove_items_from_limited_shop(shop: StringName, items: Array, quantities := []) -> void:
	var counts := {}
	var all: Array[StringName] = []
	for index in items.size():
		var id := _bag.item_id(items[index])
		if _given(quantities, index):
			counts[id] = int(counts.get(id, 0)) + int(quantities[index])
		else:
			all.append(id)
	_shops().unstock(shop, counts)
	_shops().unstock(shop, all)


## Opens the Pokémon shop of `goods`, species (by symbol or national
## number) with their `prices` and `params` (a level, or Studio's hash of
## the Pokémon), and waits; or of a limited Pokémon shop's symbol, `prices`
## then species -> price over its own. `TMP1` and the background as
## `open_shop`'s.
func pokemon_shop_open(
	goods: Variant, prices: Variant = [], params: Variant = [], options := {}
) -> void:
	var opened := {"background": _background(options)}
	var shown: Variant = goods
	if goods is Array:
		shown = _entries(goods, prices, params, [])
	elif prices is Dictionary:
		var counted := {}
		for id: Variant in prices:
			counted[_species_id(id)] = prices[id]
		opened["prices"] = counted
	await _leave(_shops().open_pokemon(shown, opened))


## Makes the limited Pokémon shop `shop`, or adds to it: species `ids` with
## their `prices`, `params` and `quantities` (1 if none given); one with no
## price or no param is left out. `{"shop_rewrite": true}` empties it
## first.
func add_new_pokemon_shop(
	shop: StringName, ids: Array, prices: Array, params: Array, quantities := [], options := {}
) -> void:
	var entries := _entries(ids, prices, params, quantities)
	_shops().stock_pokemon(shop, entries, _option(options, "shop_rewrite"))


## Adds Pokémon to the limited Pokémon shop `shop`, as `add_new_pokemon_shop`;
## `{"pkm_rewrite": true}` puts each in place of the one of its species and
## form.
func add_pokemon_to_shop(
	shop: StringName, ids: Array, prices: Array, params: Array, quantities := [], options := {}
) -> void:
	var entries := _entries(ids, prices, params, quantities)
	if _option(options, "pkm_rewrite"):
		var all := entries.map(
			func(entry: Dictionary) -> Dictionary:
				return {"species": entry["species"], "form": entry.get("form", 0)}
		)
		_shops().unstock_pokemon(shop, all)
	_shops().stock_pokemon(shop, entries)


## Takes `quantities` of species `ids` (of the form each `param_form` hash
## names, else 0) out of the limited Pokémon shop `shop`; all of one with
## no quantity given.
func remove_pokemon_from_shop(
	shop: StringName, ids: Array, param_form := [], quantities := []
) -> void:
	var entries := []
	for index in ids.size():
		var entry := {"species": _species_id(ids[index]), "form": 0}
		if _given(param_form, index) and param_form[index] is Dictionary:
			entry["form"] = int(
				(_hash_options.call(param_form[index]) as Dictionary).get("form", 0)
			)
		if _given(quantities, index):
			entry["count"] = int(quantities[index])
		entries.append(entry)
	_shops().unstock_pokemon(shop, entries)


## `PFM.game_state.shop.create_new_pokemon_shop`: `add_new_pokemon_shop`.
func create_new_pokemon_shop(
	shop: StringName, ids: Array, prices: Array, params: Array, quantities := [], options := {}
) -> void:
	add_new_pokemon_shop(shop, ids, prices, params, quantities, options)


## `PFM.game_state.shop.refill_pokemon_shop`: `add_pokemon_to_shop`.
func refill_pokemon_shop(
	shop: StringName, ids: Array, prices := [], params := [], quantities := [], options := {}
) -> void:
	add_pokemon_to_shop(shop, ids, prices, params, quantities, options)


## `PFM.game_state.shop.create_new_limited_shop`: `add_limited_shop`.
func create_new_limited_shop(
	shop: StringName, items := [], quantities := [], options := {}
) -> void:
	add_limited_shop(shop, items, quantities, options)


## `PFM.game_state.shop.refill_limited_shop`: `add_items_to_limited_shop`.
func refill_limited_shop(shop: StringName, items := [], quantities := []) -> void:
	add_items_to_limited_shop(shop, items, quantities)


## `PFM.game_state.shop.remove_from_limited_shop`:
## `remove_items_from_limited_shop`.
func remove_from_limited_shop(shop: StringName, items: Array, quantities := []) -> void:
	remove_items_from_limited_shop(shop, items, quantities)


## `PFM.game_state.shop.remove_from_pokemon_shop`: `remove_pokemon_from_shop`.
func remove_from_pokemon_shop(
	shop: StringName, ids: Array, param_form := [], quantities := []
) -> void:
	remove_pokemon_from_shop(shop, ids, param_form, quantities)


## The interpreter's French names: `open_shop`.
func ouvrir_magasin(goods: Variant, prices := {}, options := {}) -> void:
	await open_shop(goods, prices, options)


## `add_limited_shop`.
func ajouter_un_magasin_limite(
	shop: StringName, items := [], quantities := [], options := {}
) -> void:
	add_limited_shop(shop, items, quantities, options)


## `add_items_to_limited_shop`.
func ajouter_objets_magasin(shop: StringName, items := [], quantities := []) -> void:
	add_items_to_limited_shop(shop, items, quantities)


## `remove_items_from_limited_shop`.
func enlever_objets_magasin(shop: StringName, items: Array, quantities := []) -> void:
	remove_items_from_limited_shop(shop, items, quantities)


## `pokemon_shop_open`.
func ouvrir_magasin_pokemon(
	goods: Variant, prices: Variant = [], params: Variant = [], options := {}
) -> void:
	await pokemon_shop_open(goods, prices, params, options)


## `add_new_pokemon_shop`.
func ajouter_nouveau_magasin_pokemon(
	shop: StringName, ids: Array, prices: Array, params: Array, quantities := [], options := {}
) -> void:
	add_new_pokemon_shop(shop, ids, prices, params, quantities, options)


## `add_pokemon_to_shop`.
func ajouter_pokemon_au_magasin(
	shop: StringName, ids: Array, prices: Array, params: Array, quantities := [], options := {}
) -> void:
	add_pokemon_to_shop(shop, ids, prices, params, quantities, options)


## `remove_pokemon_from_shop`.
func enlever_pokemon_du_magasin(
	shop: StringName, ids: Array, param_form := [], quantities := []
) -> void:
	remove_pokemon_from_shop(shop, ids, param_form, quantities)


## `PFM.game_state.shop.shop_list[shop]`: the limited shop's items and
## counts left; empty if there is none.
func shop_list(shop: StringName) -> Dictionary:
	return _shops().stock_of(shop)


## `PFM.game_state.shop.pokemon_shop_list[shop]`: the limited Pokémon
## shop's entries; empty if there is none.
func pokemon_shop_list(shop: StringName) -> Array[Dictionary]:
	return _shops().pokemon_stock_of(shop)


## Opens the bag to sell (`GamePlay::Bag.new(:shop).main`) and waits.
func sell_items() -> void:
	var screen := _events.walkers.screens.open(&"bag", {"mode": &"sell"})
	if screen != null and not screen.is_closed():
		await screen.closed


## True if the bag holds an item a shop pays for: the cashier's question
## before selling.
func has_items_to_sell() -> bool:
	for pocket: Dictionary in _events.bag.config().pockets:
		for id in _events.bag.items(StringName(str(pocket["id"]))):
			if _shops().sell_price(id) > 0:
				return true
	return false


func _shops() -> WgShopsService:
	return _events.shops


## Waits until `screen` closes, then writes `TMP1`, and waits two ticks as
## the reference.
func _leave(screen: WgShopScreen) -> void:
	var left := NOTHING
	if screen != null:
		if not screen.is_closed():
			await screen.closed
		left = SOLD_OUT if screen.sold_out else mini(screen.bought.size(), 2)
	_context.set_value(TMP1, left)
	_context.wait_after(2.0 / 60.0)


## Studio's keyword `key` (`shop_rewrite: true`) given in `options`; false
## if not.
static func _option(options: Dictionary, key: String) -> bool:
	return bool(options.get(key, false))


## True unless `options` says `show_background: false`.
static func _background(options: Dictionary) -> bool:
	return bool(options.get("show_background", true))


## True if `list` has a value at `index`.
static func _given(list: Array, index: int) -> bool:
	return index < list.size() and list[index] != null


## `items` -> their `quantities`, 1 each if none given.
func _counts(items: Array, quantities: Array) -> Dictionary:
	var counts := {}
	for index in items.size():
		var id := _bag.item_id(items[index])
		var count := int(quantities[index]) if _given(quantities, index) else 1
		counts[id] = int(counts.get(id, 0)) + count
	return counts


## The species id of `id`, a symbol or a national number.
func _species_id(id: Variant) -> StringName:
	if id is int:
		var found: WgSpecies = _events.species.of_number(id)
		if found != null:
			return found.id
	return StringName(str(id))


## The shop's entries for species `ids`: each with its price, its param (a
## level, or Studio's hash) and its quantity; one with no price or param
## left out, as the reference's.
func _entries(ids: Array, prices: Array, params: Array, quantities: Array) -> Array:
	var entries := []
	for index in ids.size():
		if not _given(prices, index) or not _given(params, index):
			continue
		var param: Variant = params[index]
		var entry := {"level": param}
		if param is Dictionary:
			entry = _hash_options.call(param)
			entry["level"] = (param as Dictionary).get("level", 5)
		entry["species"] = _species_id(ids[index])
		entry["price"] = int(prices[index])
		if _given(quantities, index):
			entry["count"] = int(quantities[index])
		entries.append(entry)
	return entries
