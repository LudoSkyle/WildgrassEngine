## Mega Evolution on Studio's battle screen (feature 33, step 11), as the
## reference's, every number read from its code: the Mega button on the
## moves, and the Mega Evolution's animation over the Pokémon. Each takes
## the screen.
extends RefCounted

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Pictures := preload("res://addons/wildgrass/battle/battle_screen_pictures.gd")

## The Mega button on the moves: `battle/button_mega`, lit
## `battle/button_mega_activated`; its Y key at (3, 9), its word at (23, 9)
## in colour 10.
const BUTTON := Vector2(2, 183)
const KEY_AT := Vector2(3, 9)
const WORD_AT := Vector2(23, 9)
const WORD_COLOR := 10
const PICTURES: Array[String] = ["battle/button_mega", "battle/button_mega_activated"]
## The animation's pictures, in `animations/mega-evolution/` next to the
## interface's folder: its sheet of 8 by 8 cells, shown twice as large,
## its origin at (64, 90) of a cell; the ring and the stars, their origin
## at (95, 148); the Mega icon, its origin at (128, 140).
const ANIMATIONS := "../animations/mega-evolution"
const SHEET := "mega-evolution"
const CELLS := 8
const SHEET_ZOOM := 2.0
const SHEET_ORIGIN := Vector2(64, 90)
const RING_ORIGIN := Vector2(95, 148)
const ICON_ORIGIN := Vector2(128, 140)
## Its stages: each sheet, the rows it leaves out at its end and its
## seconds; the Pokémon's new picture before the last, which plays with
## the stars (zoom 1 to 1.5, fading out in 0.25 s), the ring (zoom 0.7 to
## 2.5 in 0.5 s, fading out in 0.25 s) and the icon (fading out in 1.5 s).
const STAGES: Array[Array] = [["", 0, 0.8], ["-1", 1, 0.7], ["-2", 2, 0.6], ["-3", 4, 0.5]]
const STARS_SECONDS := 0.25
const STARS_ZOOM := Vector2(1.0, 1.5)
const RING_SECONDS := 0.5
const RING_FADE := 0.25
const RING_ZOOM := Vector2(0.7, 2.5)
const ICON_SECONDS := 1.5


## Builds the Mega button on the moves, hidden.
static func build(screen: WgStudioBattleScreen) -> void:
	var frame := screen._frame
	var at := BUTTON - (screen.get_node(screen.box) as Control).position
	var button := frame.sprite(screen.get_node(screen.moves_panel), PICTURES[0], at)
	button.name = String(screen.mega_button).get_file()
	button.visible = false
	var key := frame.sprite(button, "", KEY_AT)
	key.name = "Key"
	key.texture = _Frame.cell(frame.picture("pokedex/key_short"), _Frame.KEY_CELLS[2], 10, 5)
	var written := frame.label(
		button, WORD_AT, 0, HORIZONTAL_ALIGNMENT_LEFT, WORD_COLOR, "0", false, 16
	)
	written.name = "Word"
	# Built before the screen has its texts: the frame's.
	written.text = frame.texts.label(screen.mega_text)


## The button shown if `own` may Mega Evolve, lit once asked.
static func show(screen: WgStudioBattleScreen, own: WgBattler) -> void:
	var button := screen.get_node_or_null(screen.mega_button) as TextureRect
	if button == null:
		return
	button.visible = own != null and screen.battle.can_mega_evolve(own)
	button.texture = screen._frame.picture(PICTURES[1 if screen.mega_asked else 0])


## `battler`'s Mega Evolution (a `form` event, `what` `mega`), as the
## reference's, played even with the animations off: the sound, the sheets
## over its picture, its new picture under the last with the stars, the
## ring and the icon, then its cry. Without the sheet, the engine's.
static func play(screen: WgStudioBattleScreen, event: WgBattleEvent) -> void:
	var battler := event.battler
	var folder := screen.look.interface_folder.path_join(ANIMATIONS).simplify_path()
	if _Look.picture(screen.look, folder, SHEET) == null:
		await _Pictures.change_form(screen, event)
		return
	var slot := screen._slot_of(battler)
	var layer := Node2D.new()
	layer.name = "MegaEvolution"
	screen.add_child(layer)
	layer.position = screen._anchor(slot)
	var sheet := Sprite2D.new()
	sheet.centered = false
	sheet.hframes = CELLS
	sheet.vframes = CELLS
	sheet.scale = Vector2.ONE * SHEET_ZOOM
	sheet.position = -SHEET_ORIGIN * SHEET_ZOOM
	layer.add_child(sheet)
	var ring := _sprite(layer, _Look.picture(screen.look, folder, SHEET + "-ring"), RING_ORIGIN)
	var stars := _sprite(layer, _Look.picture(screen.look, folder, SHEET + "-star"), RING_ORIGIN)
	var icon := _sprite(layer, _Look.picture(screen.look, folder, "icon_mega"), ICON_ORIGIN)
	screen._sound(&"mega_evolve")
	for stage: Array in STAGES:
		sheet.texture = _Look.picture(screen.look, folder, SHEET + str(stage[0]))
		var count := CELLS * (CELLS - int(stage[1]))
		var seconds := float(stage[2])
		if stage[1] != 4:
			await screen._animate(seconds, func(t: float) -> void: sheet.frame = _cell(t, count))
			continue
		_Pictures.show_form(screen, battler)
		await screen._animate(
			ICON_SECONDS,
			func(t: float) -> void:
				var passed := t * ICON_SECONDS
				sheet.frame = _cell(minf(passed / seconds, 1.0), count)
				_grow(stars, passed, STARS_SECONDS, STARS_SECONDS, STARS_ZOOM)
				_grow(ring, passed, RING_SECONDS, RING_FADE, RING_ZOOM)
				_grow(icon, passed, ICON_SECONDS, ICON_SECONDS, Vector2.ONE)
		)
	layer.queue_free()
	screen._cry(battler)


## The cell of a sheet's `count` at `t` (0 to 1) of its time, rounded.
static func _cell(t: float, count: int) -> int:
	return clampi(roundi(t * (count - 1)), 0, count - 1)


## A sprite of `texture` on `layer`, its `origin` on the layer's, unseen.
static func _sprite(layer: Node2D, texture: Texture2D, origin: Vector2) -> Sprite2D:
	var made := Sprite2D.new()
	made.texture = texture
	made.centered = false
	made.offset = -origin
	made.modulate.a = 0.0
	layer.add_child(made)
	return made


## `sprite` `passed` seconds in: zoomed from `zoom.x` to `zoom.y` in
## `seconds`, fading out from full in `fade`; gone after.
static func _grow(
	sprite: Sprite2D, passed: float, seconds: float, fade: float, zoom: Vector2
) -> void:
	sprite.scale = Vector2.ONE * lerpf(zoom.x, zoom.y, clampf(passed / seconds, 0.0, 1.0))
	sprite.modulate.a = 1.0 - clampf(passed / fade, 0.0, 1.0)
