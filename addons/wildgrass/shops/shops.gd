# gdlint: disable=max-public-methods
# The service a game's scripts call into, and the money it may answer for.
## Shops (feature 34): the goods a shop shows and at what price, how many
## the player may buy, and the stocks of limited shops, saved with the game.
## The `shop` screen (`WgShopScreen`) asks and buys; the money is the bag's
## (`Wildgrass.bag.money`, `spend()`), unless a game replaces the service
## and answers otherwise for a `currency` (`money()`, `pay()`, `earn()`,
## `max_money()`, `money_text()`).
##
## A shop's goods are item ids, or the id of a limited shop made by
## `stock()`: its items and how many of each are left. A Pokémon shop's
## (`open_pokemon()`) are entries `{species, price, level, form, …}`, or
## the id of a limited Pokémon shop made by `stock_pokemon()`.
class_name WgShopsService
extends RefCounted

## A limited shop's stock changed.
signal changed(shop: StringName)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")

## A good's count in a shop with no stock.
const UNLIMITED := -1
## The words of an amount of money, as the message box writes a cost.
const _AMOUNT := "wg.money.amount"

@warning_ignore("shadowed_global_identifier") var log: _Log
## What the shop open now is paid in, or the bag open to sell, the one on
## top: the `currency` it was opened with; empty: the bag's money, and with
## none open. Read from the screens open, so never left from a shop gone.
var currency: StringName:
	get:
		return _currency_shown()

var _config: _ConfigRegistry
var _items: WgItemsService
var _bag: WgBagService
var _screens: WgScreensService
var _species: WgSpeciesService
## shop id -> item id -> count left, in the order stocked.
var _stocks: Dictionary[StringName, Dictionary] = {}
## Pokémon shop id -> its entries, `count` what is left, sorted.
var _pokemon_stocks: Dictionary[StringName, Array] = {}
## The currencies told as paid in money.
var _told: Dictionary[StringName, bool] = {}


func _init(
	logger: _Log,
	config_registry: _ConfigRegistry,
	items: WgItemsService,
	bag: WgBagService,
	screens: WgScreensService,
	species: WgSpeciesService
) -> void:
	log = logger
	_config = config_registry
	_items = items
	_bag = bag
	_screens = screens
	_species = species


func config() -> WgShopsConfig:
	return _config.get_config(&"shops") as WgShopsConfig


## What the player has to pay with, in the `currency` of the shop open: the
## bag's money. A game's service answers for its own currencies.
func money() -> int:
	if not currency.is_empty() and get_script() == WgShopsService and not _told.has(currency):
		_told[currency] = true
		log.warn(
			&"shops",
			"currency '%s' is paid in money: wildgrass/services/shops names no service" % currency
		)
	return _bag.money


## Takes `amount` from the player, in the `currency` of the shop open;
## false, nothing taken, if there is not enough. A game's service answers
## for its own currencies.
func pay(amount: int) -> bool:
	return _bag.spend(amount)


## Gives `amount` to the player for what is sold, in the `currency` of the
## bag open to sell. A game's service answers for its own currencies.
func earn(amount: int) -> void:
	_bag.add_money(amount)


## The most the player may have, in the `currency` of the bag open to sell:
## the bag config's `max_money`. A game's service answers for its own.
func max_money() -> int:
	return _items.bag_config().max_money


## The words shown for `key`, those of an amount or of a sentence naming
## the money (`wg.money.amount`, `wg.shop.confirm`…): `key` itself. A game's
## service answers another key for its own currencies.
func money_text(key: String) -> String:
	return key


## A number asked's options showing what `price` each comes to, in the words
## of the `currency` (`cost`, and `cost_text` if not the message box's own).
func cost_options(price: int) -> Dictionary:
	var options := {"cost": price}
	var words := money_text(_AMOUNT)
	if words != _AMOUNT:
		options["cost_text"] = words
	return options


## Opens the `shop` screen on `goods` (item ids, or a limited shop's id) and
## returns it; null, the screen not opened, when it would show nothing (an
## unknown shop logged). Options: `prices` (item id -> price, over the
## items' own), `currency` (empty: money), `background` (true), passed to
## the screen. Its `bought`,
## once closed: the items bought, each once, in order; `sold_out`: true if
## it closed itself, nothing left to show.
func open(goods: Variant, options := {}) -> WgShopScreen:
	if goods is StringName or goods is String:
		if not has(StringName(goods)):
			log.error(&"shops", "no shop '%s' to open: stock() makes it" % goods)
			return null
	var prices: Dictionary = options.get("prices", {})
	if lines(goods, prices).is_empty():
		return null
	var args := options.duplicate()
	args["goods"] = goods
	return _screens.open(&"shop", args) as WgShopScreen


## The lines a shop shows, in order: `{id, price, count}`, `count` what is
## left (`UNLIMITED` outside a limited shop). As the reference's: an unknown
## item is left out (the items service logs it), as is one at a price of 0
## or less, and one not consumed the bag already holds.
func lines(goods: Variant, prices := {}) -> Array[Dictionary]:
	var counts: Dictionary = {}
	var ids: Array = []
	if goods is StringName or goods is String:
		counts = _stocks.get(StringName(goods), {})
		ids = counts.keys()
	elif goods is Array:
		ids = goods
	var shown: Array[Dictionary] = []
	for good: Variant in ids:
		var id := StringName(str(good))
		# An unknown item: left out, the items service logs it.
		var item := _items.item(id)
		if item == null:
			continue
		var price := int(prices.get(id, item.price))
		if price <= 0 or (not item.consumed and _bag.has(id)):
			continue
		shown.append({"id": id, "price": price, "count": counts.get(id, UNLIMITED)})
	return shown


## How many of `line`'s item the player may buy now: what the money pays
## for, no more than the bag still takes, nor than is left; one at most of
## an item not consumed. 0 when the bag takes no more, or is locked.
func most(line: Dictionary) -> int:
	var id: StringName = line["id"]
	var item := _items.item(id)
	if item == null or _bag.is_locked() or not _bag.can_add(id):
		return 0
	var counted := money() / maxi(int(line["price"]), 1)
	if not item.consumed:
		return mini(counted, 1)
	var limit := _items.bag_config().max_count
	if limit > 0:
		counted = mini(counted, limit - _bag.count(id))
	if int(line["count"]) != UNLIMITED:
		counted = mini(counted, int(line["count"]))
	return counted


## What the bag is paid for one `id` sold: the shops config's `sell_rate`
## of its price, rounded down; 0: it cannot be sold.
func sell_price(id: StringName) -> int:
	var item := _items.item(id)
	if item == null:
		return 0
	# Snapped first: 100 × 0.29 is 28.999… in floats.
	return maxi(floori(snappedf(item.price * config().sell_rate, 0.0001)), 0)


## How many of `id` the player may sell now: what the bag holds, no more
## than the money still takes; 0 if it cannot be sold.
func most_sold(id: StringName) -> int:
	var price := sell_price(id)
	if price <= 0:
		return 0
	return mini(_bag.count(id), (max_money() - money()) / price)


## Sells `count` of `id`: the items leave the bag, the money comes. False,
## nothing done, if `count` is below 1 or above `most_sold()`.
func sell(id: StringName, count: int) -> bool:
	if count < 1 or count > most_sold(id):
		return false
	_bag.remove(id, count)
	earn(count * sell_price(id))
	return true


## Makes a limited shop, or adds to it: `counts`, item id -> count (an
## array of ids: one each). An item not consumed is stocked once. `replace`
## empties it first.
func stock(shop: StringName, counts: Variant, replace := false) -> void:
	var stocked: Dictionary = {} if replace else _stocks.get(shop, {})
	var counted := _counted(counts)
	for id: StringName in counted:
		var item := _items.item(id)
		if item == null:
			continue
		stocked[id] = 1 if not item.consumed else int(stocked.get(id, 0)) + int(counted[id])
	_stocks[shop] = stocked
	changed.emit(shop)


## Takes `counts` (item id -> count; an array of ids: all of each) out of
## a limited shop; an item at 0 leaves it.
func unstock(shop: StringName, counts: Variant) -> void:
	var stocked: Dictionary = _stocks.get(shop, {})
	var all := counts is Array
	var counted := _counted(counts)
	for id: StringName in counted:
		if not stocked.has(id):
			continue
		var left := 0 if all else int(stocked[id]) - int(counted[id])
		if left > 0:
			stocked[id] = left
		else:
			stocked.erase(id)
	changed.emit(shop)


## A limited shop's items and counts left, in the order stocked.
func stock_of(shop: StringName) -> Dictionary:
	return (_stocks.get(shop, {}) as Dictionary).duplicate()


## True once `stock()` made the limited shop `shop`.
func has(shop: StringName) -> bool:
	return _stocks.has(shop)


## Opens the `shop` screen on Pokémon: `goods`, entries `{species, price,
## level, form, …}` (`level` 5 if none; any option of
## `Wildgrass.pokemon.make()`), or a limited Pokémon shop's id. Options as
## `open()`'s, `prices` by species. Null, not opened, when it would show
## nothing (an unknown shop logged). Its `bought`, once closed: the
## species bought, each once, in order.
func open_pokemon(goods: Variant, options := {}) -> WgShopScreen:
	if goods is StringName or goods is String:
		if not has_pokemon(StringName(goods)):
			log.error(&"shops", "no Pokémon shop '%s' to open: stock_pokemon() makes it" % goods)
			return null
	if pokemon_lines(goods, options.get("prices", {})).is_empty():
		return null
	var args := options.duplicate()
	args["goods"] = goods
	args["pokemon"] = true
	return _screens.open(&"shop", args) as WgShopScreen


## The lines a Pokémon shop shows, in order: copies of its entries, each
## `{species, form, level, price, count, …}`, `price` the one given for its
## species if any (a limited shop's stock keeps its own), `count` what is
## left (`UNLIMITED` outside a limited shop). An unknown species is left
## out (the species service logs it), as is one at a price of 0 or less.
func pokemon_lines(goods: Variant, prices := {}) -> Array[Dictionary]:
	var limited := goods is StringName or goods is String
	var entries: Variant = _pokemon_stocks.get(StringName(goods), []) if limited else goods
	var shown: Array[Dictionary] = []
	for found: Variant in entries if entries is Array else []:
		var line := _entry(found)
		if line.is_empty() or _species.find(line["species"]) == null:
			continue
		line["price"] = int(prices.get(line["species"], line["price"]))
		if line["price"] <= 0:
			continue
		if not limited:
			line["count"] = UNLIMITED
		shown.append(line)
	return shown


## Makes a limited Pokémon shop, or adds to it: `entries`, each `{species,
## price, level, form, count, …}` (`count` 1 if none); one per species and
## form, one stocked again only adding its count; sorted by national
## number, then form. An unknown species is left out. `replace` empties it
## first.
func stock_pokemon(shop: StringName, entries: Array, replace := false) -> void:
	var stocked: Array = [] if replace else _pokemon_stocks.get(shop, [])
	for found: Variant in entries:
		var entry := _entry(found)
		if entry.is_empty() or _species.find(entry["species"]) == null:
			continue
		var at := _pokemon_at(stocked, entry)
		if at >= 0:
			stocked[at]["count"] += entry["count"]
		else:
			stocked.append(entry)
	stocked.sort_custom(_by_number)
	_pokemon_stocks[shop] = stocked
	changed.emit(shop)


## Takes `entries` (`{species, form, count}`; no count: all of it) out of
## a limited Pokémon shop; one at 0 leaves it.
func unstock_pokemon(shop: StringName, entries: Array) -> void:
	var stocked: Array = _pokemon_stocks.get(shop, [])
	for found: Variant in entries:
		var at := _pokemon_at(stocked, _entry(found))
		if at < 0:
			continue
		var given := found as Dictionary
		var left := int(stocked[at]["count"]) - int(given["count"]) if given.has("count") else 0
		if left > 0:
			stocked[at]["count"] = left
		else:
			stocked.remove_at(at)
	changed.emit(shop)


## A limited Pokémon shop's entries and counts left, sorted: copies.
func pokemon_stock_of(shop: StringName) -> Array[Dictionary]:
	var copies: Array[Dictionary] = []
	for entry: Dictionary in _pokemon_stocks.get(shop, []):
		copies.append(entry.duplicate(true))
	return copies


## True once `stock_pokemon()` made the limited Pokémon shop `shop`.
func has_pokemon(shop: StringName) -> bool:
	return _pokemon_stocks.has(shop)


func state() -> Dictionary:
	var saved := {}
	for shop: StringName in _stocks:
		var counts := {}
		for id: StringName in _stocks[shop]:
			counts[str(id)] = _stocks[shop][id]
		saved[str(shop)] = counts
	var pokemon := {}
	for shop: StringName in _pokemon_stocks:
		var entries := []
		for entry: Dictionary in _pokemon_stocks[shop]:
			var written := entry.duplicate(true)
			written["species"] = str(entry["species"])
			entries.append(written)
		pokemon[str(shop)] = entries
	return {"stocks": saved, "pokemon": pokemon}


func restore(saved: Dictionary) -> void:
	reset()
	var stocks: Variant = saved.get("stocks", {})
	for shop: Variant in stocks if stocks is Dictionary else {}:
		var counts: Variant = stocks[shop]
		var stocked := {}
		for id: Variant in counts if counts is Dictionary else {}:
			stocked[StringName(str(id))] = int(counts[id])
		_stocks[StringName(str(shop))] = stocked
	var pokemon: Variant = saved.get("pokemon", {})
	for shop: Variant in pokemon if pokemon is Dictionary else {}:
		var entries: Variant = pokemon[shop]
		var stocked := []
		for found: Variant in entries if entries is Array else []:
			var entry := _entry(found)
			if not entry.is_empty():
				stocked.append(entry)
		_pokemon_stocks[StringName(str(shop))] = stocked


func reset() -> void:
	_stocks.clear()
	_pokemon_stocks.clear()


## The `currency` of the shop, or of the bag open to sell, nearest the top
## of the screens open; empty with none.
func _currency_shown() -> StringName:
	var open_screens := _screens.stack()
	open_screens.reverse()
	for screen in open_screens:
		if screen is WgShopScreen:
			return (screen as WgShopScreen).currency
		if screen is WgBagScreen and (screen as WgBagScreen).mode == &"sell":
			return (screen as WgBagScreen).currency
	return &""


## `found` as a Pokémon shop's entry, a copy: its `species` (or `id`) a
## StringName; `level` (5), `form`, `price` and `count` (1) whole numbers;
## the rest kept. Empty if it names no species.
static func _entry(found: Variant) -> Dictionary:
	if not found is Dictionary:
		return {}
	var entry: Dictionary = (found as Dictionary).duplicate(true)
	var species := str(entry.get("species", entry.get("id", "")))
	if species.is_empty():
		return {}
	entry.erase("id")
	entry["species"] = StringName(species)
	entry["level"] = int(entry.get("level", 5))
	entry["form"] = int(entry.get("form", 0))
	entry["price"] = int(entry.get("price", 0))
	entry["count"] = int(entry.get("count", 1))
	return entry


## Where `entry`'s species and form are in `stocked`; -1 if not.
static func _pokemon_at(stocked: Array, entry: Dictionary) -> int:
	if entry.is_empty():
		return -1
	for at in stocked.size():
		if stocked[at]["species"] == entry["species"] and stocked[at]["form"] == entry["form"]:
			return at
	return -1


## By national number, then form.
func _by_number(first: Dictionary, second: Dictionary) -> bool:
	var numbers := [_species.number_of(first["species"]), _species.number_of(second["species"])]
	if numbers[0] != numbers[1]:
		return numbers[0] < numbers[1]
	return int(first["form"]) < int(second["form"])


## `counts` as item id -> count: an array, one of each.
static func _counted(counts: Variant) -> Dictionary:
	var counted := {}
	if counts is Dictionary:
		for id: Variant in counts:
			counted[StringName(str(id))] = int(counts[id])
	elif counts is Array:
		for id: Variant in counts:
			counted[StringName(str(id))] = 1
	return counted
