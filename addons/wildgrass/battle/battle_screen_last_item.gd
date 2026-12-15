## The last item the player used in a battle (feature 33, step 9), as the
## reference's X on the menu: the `battle` config's `description_action`
## shows it over the screen (`last_item`), the box hidden and the player's
## bars seen; Confirm or the key again uses it, Cancel takes it away. None
## kept, none left in the bag or no panel: the buzzer. It fades in and out
## in `FADE` seconds, the keys waiting for it. In a triple, the key is
## the reference's Shift instead: no panel; the one choosing, at a side
## place, goes to the middle (`WgBattleChoice.shift()`), the decision sound
## first; nothing at the middle, nothing more if it cannot move. Each takes
## the screen.
extends RefCounted

const _ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")
const _BattleShift := preload("res://addons/wildgrass/battle/battle_shift.gd")

## The reference's fade, in and out.
const FADE := 0.1
## What the menu picks to use it.
const PICKED := 4
## What the menu picks to shift, in a triple.
const SHIFTED := 5


## The keys on the menu or while the item shows; true if it took `event`.
static func input(screen: WgBattleScreen, event: InputEvent) -> bool:
	var panel := screen.get_node_or_null(screen.last_item) as CanvasItem
	if screen.phase == &"last_item":
		if panel.modulate.a < 1.0:
			return true
		if _key(screen, event) or screen.dialogue.is_action(event, "confirm"):
			_close(screen)
			screen._sound(&"confirm")
			screen.picked.emit(PICKED)
		elif screen.dialogue.is_action(event, "cancel"):
			_close(screen)
			screen._sound(&"cancel")
		return true
	if panel != null and panel.visible:
		# Fading out: the menu waits for it.
		return true
	if not _key(screen, event):
		return false
	if screen.battle.places() == 3:
		_shift(screen)
	else:
		_open(screen)
	return true


## The panel fades in or out by `seconds`, as its phase is.
static func update(screen: WgBattleScreen, seconds: float) -> void:
	var panel := screen.get_node_or_null(screen.last_item) as CanvasItem
	if panel == null:
		return
	var alpha := 1.0 if screen.phase == &"last_item" else 0.0
	panel.modulate.a = move_toward(panel.modulate.a, alpha, seconds / FADE)
	panel.visible = panel.modulate.a > 0.0


## The item the player may use again: the bag's last battle item if it
## holds one still; else empty.
static func item_of(screen: WgBattleScreen) -> StringName:
	var bag := screen.battle.procedures.bag
	if bag == null or bag.last_battle_item().is_empty():
		return &""
	return bag.last_battle_item() if bag.has(bag.last_battle_item()) else &""


static func _open(screen: WgBattleScreen) -> void:
	var id := item_of(screen)
	if id.is_empty() or screen.get_node_or_null(screen.last_item) == null:
		screen._sound(&"buzzer")
		return
	screen._show_last_item(screen.battle.procedures.bag.item(id))
	screen.phase = &"last_item"
	_ScreenBars.own(screen, true)
	screen._sound(&"confirm")


static func _shift(screen: WgBattleScreen) -> void:
	var own := screen._choosing
	if own == null or own.position == _BattleShift.MIDDLE:
		return
	screen._sound(&"confirm")
	if _BattleShift.can_shift(screen.battle, own):
		screen.picked.emit(SHIFTED)


static func _close(screen: WgBattleScreen) -> void:
	screen.phase = &"menu"
	_ScreenBars.own(screen, false)


## Whether `event` is the `battle` config's `description_action`.
static func _key(screen: WgBattleScreen, event: InputEvent) -> bool:
	var action := screen.battle.config.description_action
	return InputMap.has_action(action) and event.is_action_pressed(action)
