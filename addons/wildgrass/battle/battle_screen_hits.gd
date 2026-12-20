## A Pokémon hit or fainting on the battle screen (feature 33): its hit's
## sounds, its blinking and its bar going down; its cry, its sinking and
## its fading. Each takes the screen.
extends RefCounted

const _ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")


## A move's hit sounds by its effectiveness; its target blinks; the gauge
## goes down 1 HP a frame, in 12 to 60 frames.
static func hp(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var slot := screen._shown.find(event.battler)
	var sprite := screen._picture(slot if slot >= 0 else event.battler.side)
	if not event.what.is_empty():
		screen._sound(StringName("move_" + event.what))
		for _blink in screen.BLINKS:
			sprite.visible = false
			await screen._wait(screen.BLINK / 2.0)
			sprite.visible = true
			await screen._wait(screen.BLINK / 2.0)
	if slot < 0:
		return
	var bar := screen._bar(slot)
	var frames := clampi(absi(event.from - event.to), screen.HP_FRAMES_MIN, screen.HP_FRAMES_MAX)
	await screen._animate(
		frames * screen.FRAME,
		func(t: float) -> void: bar.show_hp(roundi(lerpf(event.from, event.to, t)))
	)


## It cries, sinks and fades (from hidden, out of reach, unseen); its bar
## goes. The `last` of its side to faint in the events played, the battle
## won or lost with it: the victory's music, or the defeat's.
static func faint(screen: WgBattleScreen, battler: WgBattler, last := true) -> void:
	var side := battler.side
	var slot := screen._shown.find(battler)
	var sprite := screen._picture(slot if slot >= 0 else side)
	screen._sound(&"faint")
	screen._cry(battler)
	if last and side == 1 and screen.battle.result == &"won":
		_ScreenTrainer.victory_music(screen)
	elif last and side == 0 and screen.battle.result == &"lost":
		_ScreenTrainer.lost_music(screen)
	var from := sprite.position
	var alpha := sprite.modulate.a
	await screen._animate(
		screen.FAINT,
		func(t: float) -> void:
			sprite.position = from + Vector2(0.0, screen.FAINT_SINK * t)
			sprite.modulate.a = alpha * (1.0 - t)
	)
	sprite.visible = false
	screen._bar(slot if slot >= 0 else side).shown = false
	if slot >= 0:
		screen._shown[slot] = null


## True if no Pokémon of `side` faints in `events` from `at` on: the one
## fainting before `at` is its side's last of the turn.
static func last_faint(events: Array[WgBattleEvent], at: int, side: int) -> bool:
	for index in range(at, events.size()):
		var event := events[index]
		if event.kind == &"faint" and event.battler != null and event.battler.side == side:
			return false
	return true
