## The bars on the battle screen as the reference's shows them with its
## move animations off (feature 33, step 8): the foes' while the player
## chooses, the player's hidden (its `bars_action` shows them); all gone
## once a move went through; one back when its Pokémon's HP changes, its
## experience grows or it comes in. Each takes the screen.
extends RefCounted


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


## Shows the bar of `slot` (`shown`), only over a Pokémon shown there.
static func _show_bar(screen: WgBattleScreen, slot: int, shown: bool) -> void:
	var bar := screen._bar(slot)
	var battler := screen._shown[slot]
	if bar != null:
		bar.visible = shown and battler != null
