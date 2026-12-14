## A battle's script on the battle screen (feature 33, step 11): its
## ambience, its music's pitch, its waits; its trainer coming in to speak,
## as the reference's sample script: from the right to `SPEAK_AT` in
## `SPEAK_SECONDS`, the bars going, then back out. Each takes the screen.
## A line's speaker named over the box.
extends RefCounted

const _ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")
const _Properties := preload("res://addons/wildgrass/dialogue/message_properties.gd")
const _Dress := preload("res://addons/wildgrass/dialogue/message_dress.gd")

## Where the speaking trainer's picture stands, across the screen, and how
## long it takes to come and to go.
const SPEAK_AT := 290.0
const SPEAK_SECONDS := 0.4
const SCREEN_WIDTH := 320.0


## Plays an `ambience`, `music` or `wait` event.
static func play(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var audio := screen.audio
	match event.kind:
		&"ambience":
			if audio == null:
				return
			if event.what.is_empty():
				audio.fade_ambience(float(event.values.get("seconds", 0.0)))
			else:
				audio.play_ambience(
					event.what,
					float(event.values.get("volume", 1.0)),
					float(event.values.get("pitch", 1.0))
				)
		&"music":
			if audio != null:
				# Its name first: the service is set up.
				var playing := audio.music_name()
				var volume := float(audio.music.playing().get("volume", 1.0))
				audio.play_music(playing, volume, float(event.values.get("pitch", 1.0)))
		&"wait":
			await screen._wait(float(event.values.get("seconds", 0.0)))


## The foe's first trainer's picture (`sprite`) comes in to speak
## (`coming`), the bars going, or goes back out its width off the screen;
## once gone, back where and as it was, for the end's move.
static func speak(screen: WgBattleScreen, sprite: Sprite2D, coming: bool) -> void:
	if sprite == null:
		return
	var off := SCREEN_WIDTH + sprite.texture.get_width() if sprite.texture != null else SCREEN_WIDTH
	if coming:
		sprite.set_meta(&"spoken_from", [sprite.position.x, sprite.modulate.a, sprite.visible])
		_ScreenBars.moved(screen)
		sprite.visible = true
		sprite.modulate.a = 1.0
	var from := off if coming else SPEAK_AT
	var to := SPEAK_AT if coming else off
	await screen._animate(
		SPEAK_SECONDS, func(t: float) -> void: sprite.position.x = lerpf(from, to, t)
	)
	if not coming and sprite.has_meta(&"spoken_from"):
		var was: Array = sprite.get_meta(&"spoken_from")
		sprite.remove_meta(&"spoken_from")
		sprite.position.x = float(was[0])
		sprite.modulate.a = float(was[1])
		sprite.visible = bool(was[2])


## `text` without the properties it sets in its own words (`[speaker=…]`,
## `[align=…]`…); its speaker's name, translated, shown in the screen's
## `speaker` window in its `speaker_color`, placed over the box; no name,
## the window hidden.
static func show_speaker(screen: WgBattleScreen, text: String) -> String:
	var options := {}
	text = _Properties.take(text, options, screen.services.log)
	if options.has("speaker"):
		options["speaker"] = screen._label(str(options["speaker"]))
	var window := screen.get_node_or_null(screen.speaker) as Control
	var written := screen.get_node_or_null(screen.speaker_name) as Label
	var variation := window.theme_type_variation if window != null else &""
	_Dress.speaker(window, written, options, variation)
	if window != null and window.visible:
		screen._place_speaker(window)
	return text
