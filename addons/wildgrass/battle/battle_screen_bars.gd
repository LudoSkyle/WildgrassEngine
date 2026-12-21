## The bars on the battle screen as the reference's shows them with its
## move animations off (feature 33, step 8): the foes' while the player
## chooses, the player's hidden (its `bars_action` shows them); all gone
## once a move went through; one back when its Pokémon's HP changes, its
## experience grows or it comes in. Each takes the screen.
extends RefCounted

const _ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")


## Hides each place's picture and bar; in a double or a triple, each bar at
## its `double_bars` or `triple_bars` place, a triple's and a rotation
## battle's compact (`WgBattleBar.compact()`); a foe's without its HP in
## figures nor experience.
static func setup(screen: WgBattleScreen) -> void:
	for slot in screen.pictures.size():
		if screen._picture(slot) != null:
			screen._picture(slot).visible = false
		var bar := screen._bar(slot)
		if bar == null:
			continue
		# At once, unlike `shown`: in its place, as the reference's.
		bar.visible = false
		bar.texts = screen.texts
		var placed: Variant = _ScreenPlaces.bar(screen, slot)
		if placed != null:
			bar.position = placed
		if _ScreenPlaces.drawn(screen) == 3:
			bar.compact()
		for path: NodePath in [bar.hp_label, bar.experience_gauge] if slot % 2 == 1 else []:
			var hidden := bar.get_node_or_null(path) as CanvasItem
			if hidden != null:
				hidden.visible = false


## The player chooses: the foes' bars shown, the player's hidden.
static func choosing(screen: WgBattleScreen) -> void:
	for slot in screen._shown.size():
		_show_bar(screen, slot, slot % 2 == 1)


## A move went through: every bar goes.
static func moved(screen: WgBattleScreen) -> void:
	for slot in screen._shown.size():
		_show_bar(screen, slot, false)


## `battler`'s bar comes back, if it is shown.
static func show(screen: WgBattleScreen, battler: WgBattler) -> void:
	var slot := screen._shown.find(battler)
	if slot >= 0:
		_show_bar(screen, slot, true)


## The player's bars shown (`shown`) or hidden, the box the other way: the
## reference's Y on the menu.
static func own(screen: WgBattleScreen, shown: bool) -> void:
	screen._show_box(not shown)
	for slot in screen._shown.size():
		if slot % 2 == 0:
			_show_bar(screen, slot, shown)


## The HP the screen shows of `battler`, as far as the turn has played: the
## bar's at its place; none shows it there, its HP as it is now.
static func hp_shown(screen: WgBattleScreen, battler: WgBattler) -> int:
	var slot := screen._shown.find(battler)
	var bar := screen._bar(slot) if slot >= 0 else null
	if bar != null and bar.battler == battler:
		return bar.hp
	return battler.hp


## Shows the bar of `slot` (`shown`), only over a Pokémon shown there.
static func _show_bar(screen: WgBattleScreen, slot: int, shown: bool) -> void:
	var bar := screen._bar(slot)
	var battler := screen._shown[slot]
	if bar != null:
		bar.shown = shown and battler != null
