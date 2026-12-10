## Shops (feature 34): the goods a shop shows and at what price, how many
## the player may buy, and the stocks of limited shops, saved with the game.
## The `shop` screen (`WgShopScreen`) asks and buys; the money is the bag's
## (`Wildgrass.bag.money`, `spend()`).
##
## A shop's goods are item ids, or the id of a limited shop made by
## `stock()`: its items and how many of each are left.
class_name WgShopsService
extends RefCounted

## A limited shop's stock changed.
signal changed(shop: StringName)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")

## A good's count in a shop with no stock.
const UNLIMITED := -1

@warning_ignore("shadowed_global_identifier") var log: _Log

var _config: _ConfigRegistry
var _items: WgItemsService
var _bag: WgBagService
var _screens: WgScreensService
## shop id -> item id -> count left, in the order stocked.
var _stocks: Dictionary[StringName, Dictionary] = {}


func _init(
	logger: _Log,
	config_registry: _ConfigRegistry,
	items: WgItemsService,
	bag: WgBagService,
	screens: WgScreensService
) -> void:
	log = logger
	_config = config_registry
	_items = items
	_bag = bag
	_screens = screens


func config() -> WgShopsConfig:
	return _config.get_config(&"shops") as WgShopsConfig


## Opens the `shop` screen on `goods` (item ids, or a limited shop's id) and
## returns it; null, the screen not opened, when it would show nothing (an
## unknown shop logged). Options: `prices` (item id -> price, over the
## items' own), `background` (true), passed to the screen. Its `bought`,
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
## an item not consumed. 0 when the bag takes no more.
func most(line: Dictionary) -> int:
	var id: StringName = line["id"]
	var item := _items.item(id)
	if item == null or not _bag.can_add(id):
		return 0
	var counted := _bag.money / maxi(int(line["price"]), 1)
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
	return mini(_bag.count(id), (_items.bag_config().max_money - _bag.money) / price)


## Sells `count` of `id`: the items leave the bag, the money comes. False,
## nothing done, if `count` is below 1 or above `most_sold()`.
func sell(id: StringName, count: int) -> bool:
	if count < 1 or count > most_sold(id):
		return false
	_bag.remove(id, count)
	_bag.add_money(count * sell_price(id))
	return true


## As the reference's article: `text` begins with A, E, I, O, U or Y.
static func begins_with_vowel(text: String) -> bool:
	return not text.is_empty() and text[0] in ["A", "E", "I", "O", "U", "Y"]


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


func state() -> Dictionary:
	var saved := {}
	for shop: StringName in _stocks:
		var counts := {}
		for id: StringName in _stocks[shop]:
			counts[str(id)] = _stocks[shop][id]
		saved[str(shop)] = counts
	return {"stocks": saved}


func restore(saved: Dictionary) -> void:
	_stocks.clear()
	var stocks: Variant = saved.get("stocks", {})
	for shop: Variant in stocks if stocks is Dictionary else {}:
		var counts: Variant = stocks[shop]
		var stocked := {}
		for id: Variant in counts if counts is Dictionary else {}:
			stocked[StringName(str(id))] = int(counts[id])
		_stocks[StringName(str(shop))] = stocked


func reset() -> void:
	_stocks.clear()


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
