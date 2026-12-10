## The chosen move's description on the battle screen (feature 33, step
## 9), as the reference's X on the moves: the `battle` config's
## `description_action` shows it over the screen, the box hidden and the
## player's bars seen; it or Cancel takes it away. It fades in and out in
## `FADE` seconds, the keys waiting for it. Each takes the screen.
extends RefCounted

const _ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")
const _ScreenChoice := preload("res://addons/wildgrass/battle/battle_screen_choice.gd")

## The reference's fade, in and out.
const FADE := 0.1


## The keys while the moves or the description show; true if it took
## `event`.
static func input(screen: WgBattleScreen, event: InputEvent) -> bool:
	var panel := screen.get_node_or_null(screen.description) as CanvasItem
	if screen.phase == &"description":
		if (
			panel.modulate.a >= 1.0
			and (_key(screen, event) or screen.dialogue.is_action(event, "cancel"))
		):
			_close(screen)
		return true
	if panel != null and panel.visible:
		# Fading out: the moves wait for it.
		return true
	if not _key(screen, event):
		return false
	_open(screen)
	return true


## The description fades in or out by `seconds`, as its phase is.
static func update(screen: WgBattleScreen, seconds: float) -> void:
	var panel := screen.get_node_or_null(screen.description) as CanvasItem
	if panel == null:
		return
	var alpha := 1.0 if screen.phase == &"description" else 0.0
	panel.modulate.a = move_toward(panel.modulate.a, alpha, seconds / FADE)
	panel.visible = panel.modulate.a > 0.0


## The chosen move's description shown, if the screen has one; else the
## buzzer.
static func _open(screen: WgBattleScreen) -> void:
	var slot := screen._choosing.moves[screen._move_at]
	var move := screen._find_move(slot.move)
	if move == null or screen.get_node_or_null(screen.description) == null:
		screen._sound(&"buzzer")
		return
	screen._show_description(move)
	screen.phase = &"description"
	_ScreenBars.own(screen, true)
	screen._sound(&"confirm")


## `move`'s words on the `description` panel's labels, its PP the chosen
## slot's.
static func write(screen: WgBattleScreen, move: WgMove) -> void:
	var at := String(screen.description) + "/"
	var words := screen.description_texts
	var slot := screen._choosing.moves[screen._move_at]
	var none := screen._label(words[4])
	var shown := {
		"Name": screen._label(move.name),
		"Type": _ScreenChoice.type_name(screen, move),
		"Category": screen._label(screen.category_texts[move.category]),
		"Power": str(move.power) if move.power > 0 else none,
		"Accuracy": str(move.accuracy) if move.accuracy > 0 else none,
	}
	for index in 4:
		var part: String = ["Type", "Category", "Power", "Accuracy"][index]
		shown[part] = "%s %s" % [screen._label(words[index]), shown[part]]
	shown["Pp"] = screen._label(screen.pp_text, {"pp": slot.pp, "max": slot.max_pp})
	shown["Text"] = screen._label(move.description)
	for part: String in shown:
		screen._set_text(at + part, shown[part])


static func _close(screen: WgBattleScreen) -> void:
	screen.phase = &"moves"
	_ScreenBars.own(screen, false)
	screen._sound(&"cancel")


## Whether `event` is the `battle` config's `description_action`.
static func _key(screen: WgBattleScreen, event: InputEvent) -> bool:
	var action := screen.battle.config.description_action
	return InputMap.has_action(action) and event.is_action_pressed(action)
