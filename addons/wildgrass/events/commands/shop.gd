## RPG Maker's Shop Processing (feature 34): opens the shop of `goods` (item
## ids) at `prices` (item id -> price, over the items' own). The list waits
## until it closes. Like the reference's it only opens it: a game that wants
## what was bought opens the shop from a script (`Wildgrass.shops.open()`).
class_name WgEventShop
extends WgEventCommand

@export var goods: Array[StringName] = []
@export var prices: Dictionary = {}
## What it is paid in (`WgShopsService.currency`); empty: money.
@export var currency := &""


func run(running: _Run) -> bool:
	var shops: WgShopsService = running.events.shops
	if shops == null:
		running.events.report_unsupported("a shop (no shops service)")
		return true
	var screen := shops.open(goods, {"prices": prices, "currency": currency})
	if screen != null:
		# Held weakly: the screen is freed once closed.
		var shown: WeakRef = weakref(screen)
		running.hold(
			func() -> bool:
				var open := shown.get_ref() as WgShopScreen
				return open != null and not open.is_closed()
		)
	return true
