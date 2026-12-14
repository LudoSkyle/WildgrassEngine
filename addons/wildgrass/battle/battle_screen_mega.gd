## The Mega button on the battle screen's moves (feature 33, step 11): the
## `battle` config's `mega_action` asks the chosen Pokémon to Mega Evolve
## with its move, and back; the buzzer when it may not. Asked again each
## time the moves open. Each takes the screen.
extends RefCounted


## The moves open for `own`: nothing asked yet.
static func reset(screen: WgBattleScreen, own: WgBattler) -> void:
	screen.mega_asked = false
	screen._show_mega(own)


## The engine's button: `mega_button`, its word `mega_text`, shown if `own`
## may Mega Evolve, dimmed until asked.
static func show(screen: WgBattleScreen, own: WgBattler) -> void:
	var button := screen.get_node_or_null(screen.mega_button) as CanvasItem
	if button == null:
		return
	button.visible = own != null and screen.battle.can_mega_evolve(own)
	screen._set_text(screen.mega_button, screen._label(screen.mega_text))
	button.modulate = Color.WHITE if screen.mega_asked else Color(1, 1, 1, 0.5)


## Whether `event` is the `battle` config's `mega_action`.
static func is_key(screen: WgBattleScreen, event: InputEvent) -> bool:
	var action := screen.battle.config.mega_action
	return not action.is_empty() and InputMap.has_action(action) and event.is_action_pressed(action)


## The key pressed on the moves: asked or not, the button shown again; the
## buzzer if `own` may not Mega Evolve.
static func toggle(screen: WgBattleScreen, own: WgBattler) -> void:
	if not screen.battle.can_mega_evolve(own):
		screen._sound(&"buzzer")
		return
	screen.mega_asked = not screen.mega_asked
	screen._sound(&"confirm")
	screen._show_mega(own)
