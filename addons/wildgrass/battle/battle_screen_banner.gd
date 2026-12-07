## The banner of an ability or a held item (feature 33, step 6), by its
## Pokémon's bar: the Pokémon's name over the ability's or item's. It
## slides in from the screen's edge in 0.1 s, stays 1.2 s and slides back
## in 0.1 s, as the reference's, with the `ability` sound (the reference's
## `effect_activation_se`). The battle doesn't wait for it: the screen's
## clock moves it (`update()`), no coroutine left behind.
extends RefCounted

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

const SLIDE := 0.1
const STAY := 1.2


## Shows `event`'s banner (`ability` or `item`) from now; one up already
## starts again.
static func show(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var side := event.battler.side
	var banner := screen.get_node_or_null(screen.banners[side]) as Control
	screen._sound(&"ability")
	if banner == null:
		return
	var text := banner.get_node_or_null(^"Text") as Label
	if text != null:
		text.text = "%s\n%s" % [event.battler.name(), _name_of(screen, event)]
	if not banner.has_meta(&"rest"):
		banner.set_meta(&"rest", banner.position.x)
	banner.set_meta(&"hidden", -banner.size.x if side == 1 else screen.size.x)
	banner.set_meta(&"since", screen.clock)
	banner.visible = true
	_place(screen, banner)


## Moves each banner up to the screen's clock; hides one whose time is over.
static func update(screen: WgBattleScreen) -> void:
	for path in screen.banners:
		var banner := screen.get_node_or_null(path) as Control
		if banner != null and banner.visible and banner.has_meta(&"since"):
			_place(screen, banner)


static func _place(screen: WgBattleScreen, banner: Control) -> void:
	var passed: float = screen.clock - float(banner.get_meta(&"since"))
	var shown: float = banner.get_meta(&"rest")
	var hidden: float = banner.get_meta(&"hidden")
	if passed < SLIDE:
		banner.position.x = lerpf(hidden, shown, passed / SLIDE)
	elif passed < SLIDE + STAY:
		banner.position.x = shown
	elif passed < SLIDE * 2.0 + STAY - screen.EPSILON:
		banner.position.x = lerpf(shown, hidden, (passed - SLIDE - STAY) / SLIDE)
	else:
		banner.position.x = hidden
		banner.visible = false


static func _name_of(screen: WgBattleScreen, event: WgBattleEvent) -> String:
	if event.kind == &"item":
		return screen._label(_Items.item_name(screen.battle, event.what))
	var ability: WgAbility = screen.abilities.find(event.what) if screen.abilities != null else null
	return screen._label(ability.name) if ability != null else String(event.what)
