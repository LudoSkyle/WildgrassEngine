## The banner of an ability or a held item (feature 33, step 6), by its
## Pokémon's place: a `WgBattleBanner` for each place, as the reference's.
## It slides in from the nearer edge of the screen in 0.1 s, stays 1.2 s
## and slides back in 0.1 s, as the reference's, with the `ability` sound
## (the reference's `effect_activation_se`). The battle doesn't wait for
## it: the screen's clock moves it (`update()`), no coroutine left behind.
extends RefCounted

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

const SLIDE := 0.1
const STAY := 1.2


## Hides each place's banner; in a double, each at its `double_banners`
## place.
static func setup(screen: WgBattleScreen) -> void:
	for slot in screen.banners.size():
		var banner := screen.get_node_or_null(screen.banners[slot]) as Control
		if banner == null:
			continue
		banner.visible = false
		if screen.battle.setup.double and slot < screen.double_banners.size():
			banner.position = screen.double_banners[slot]


## Shows `event`'s banner (`ability` or `item`) from now, by its Pokémon's
## place (its side's first one if it stands on none); one up already
## starts again.
static func show(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var slot := screen._shown.find(event.battler)
	if slot < 0:
		slot = event.battler.side
	screen._sound(&"ability")
	if slot >= screen.banners.size():
		return
	var banner := screen.get_node_or_null(screen.banners[slot]) as WgBattleBanner
	if banner == null:
		return
	banner.write(event.battler, _name_of(screen, event))
	if not banner.has_meta(&"rest"):
		banner.set_meta(&"rest", banner.position.x)
	var rest: float = banner.get_meta(&"rest")
	var left := rest + banner.size.x / 2.0 < screen.size.x / 2.0
	banner.set_meta(&"hidden", -banner.size.x if left else screen.size.x)
	banner.set_meta(&"since", screen.clock)
	banner.visible = true
	_place(screen, banner)


## Moves each banner up to the screen's clock; hides one whose time is over.
static func update(screen: WgBattleScreen) -> void:
	for path in screen.banners:
		var banner := screen.get_node_or_null(path) as WgBattleBanner
		if banner != null and banner.visible and banner.has_meta(&"since"):
			_place(screen, banner)


static func _place(screen: WgBattleScreen, banner: WgBattleBanner) -> void:
	var passed: float = screen.clock - float(banner.get_meta(&"since"))
	var shown: float = banner.get_meta(&"rest")
	var hidden: float = banner.get_meta(&"hidden")
	if passed < SLIDE - screen.EPSILON:
		banner.slide_to(lerpf(hidden, shown, passed / SLIDE))
	elif passed < SLIDE + STAY:
		banner.slide_to(shown)
	elif passed < SLIDE * 2.0 + STAY - screen.EPSILON:
		banner.slide_to(lerpf(shown, hidden, (passed - SLIDE - STAY) / SLIDE))
	else:
		banner.slide_to(hidden)
		banner.visible = false


static func _name_of(screen: WgBattleScreen, event: WgBattleEvent) -> String:
	if event.kind == &"item":
		return screen._label(_Items.item_name(screen.battle, event.what))
	var ability: WgAbility = screen.abilities.find(event.what) if screen.abilities != null else null
	return screen._label(ability.name) if ability != null else String(event.what)
