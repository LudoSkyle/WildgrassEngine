## The banner of an ability or a held item (feature 33, step 6), by its
## Pokémon's place: a `WgBattleBanner` for each place's ability and one for
## its item, as the reference's, the one shown last over the other.
## It slides in from the nearer edge of the screen in 0.1 s, stays 1.2 s
## and slides back in 0.1 s, as the reference's, with the `ability` sound
## (the reference's `effect_activation_se`). The battle doesn't wait for
## it: the screen's clock moves it (`update()`), no coroutine left behind.
extends RefCounted

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")

const SLIDE := 0.1
const STAY := 1.2


## Hides each place's banners; in a double or a triple, each at its
## `double_banners` or `triple_banners` place.
static func setup(screen: WgBattleScreen) -> void:
	for paths: Array[NodePath] in [screen.banners, screen.item_banners]:
		for slot in paths.size():
			var banner := screen.get_node_or_null(paths[slot]) as Control
			if banner == null:
				continue
			banner.visible = false
			var placed: Variant = _ScreenPlaces.banner(screen, slot)
			if placed != null:
				banner.position = placed


## Shows `event`'s banner (`ability` or `item`) from now, by its Pokémon's
## place (its side's first one if it stands on none), over the place's
## other; one up already starts again.
static func show(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var slot := screen._shown.find(event.battler)
	if slot < 0:
		slot = event.battler.side
	screen._sound(&"ability")
	var item := event.kind == &"item"
	var banner := _at(screen, screen.item_banners if item else screen.banners, slot)
	if banner == null:
		return
	var other := _at(screen, screen.banners if item else screen.item_banners, slot)
	if other != null and other.get_index() > banner.get_index():
		banner.get_parent().move_child(banner, other.get_index())
	banner.texts = screen.texts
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
	for path in screen.banners + screen.item_banners:
		var banner := screen.get_node_or_null(path) as WgBattleBanner
		if banner != null and banner.visible and banner.has_meta(&"since"):
			_place(screen, banner)


## The banner of `paths` at `slot`, if there is one.
static func _at(screen: WgBattleScreen, paths: Array[NodePath], slot: int) -> WgBattleBanner:
	if slot >= paths.size():
		return null
	return screen.get_node_or_null(paths[slot]) as WgBattleBanner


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
