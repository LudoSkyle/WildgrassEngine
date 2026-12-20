## Two Pokémon of a side changing places on the battle screen (feature 33),
## a `swap` event: a triple's Shift, called back then sent out, as the
## reference's; Ally Switch, a mosaic over each picture as it changes, as
## the reference's. Each takes the screen.
extends RefCounted

const _ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")
const _ScreenIntro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")
const _ScreenPictures := preload("res://addons/wildgrass/battle/battle_screen_pictures.gd")
const _ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")

## Ally Switch's mosaic, as the reference's: its blocks grow from 1 pixel
## to `MOSAIC` in `MOSAIC_TIME`, the picture changes, then they shrink back
## as long.
const MOSAIC := 10.0
const MOSAIC_TIME := 0.25


## The `swap` event `event` played: a Shift's, an Ally Switch's; any other
## at once (`_ScreenPictures.swap()`).
static func play(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var battler := event.battler
	var other: WgBattler = event.values.get("other")
	var from := screen._shown.find(battler)
	var to := screen._shown.find(other) if other != null else -1
	if to < 0:
		to = _ScreenPlaces.slot(screen, battler.side, battler.position)
	if from < 0 or from == to:
		_ScreenPictures.swap(screen, event)
		return
	match event.what:
		&"shift":
			await _shift(screen, battler, other)
		&"ally_switch" when other != null and screen._shown[to] == other:
			await _ally_switch(screen, battler, other, from, to)
		_:
			_ScreenPictures.swap(screen, event)


## A Shift, as the reference's: `battler` called back from `from`, then the
## middle's `other` if it stands; `battler` sent out at the middle, then
## `other` at its new place if it stands (a fainted one's bar stays gone).
static func _shift(screen: WgBattleScreen, battler: WgBattler, other: WgBattler) -> void:
	var stands := other != null and other.is_alive()
	# Each at the HP its bar showed, not as it is once the turn is over.
	var hp := _ScreenBars.hp_shown(screen, battler)
	var other_hp := _ScreenBars.hp_shown(screen, other) if stands else 0
	await screen._recall(battler)
	if stands and screen._shown.has(other):
		await screen._recall(other)
	await screen._send_out(_sent(battler, hp))
	if stands:
		await screen._send_out(_sent(other, other_hp))


## `battler` sent out at its place, at `hp` HP.
static func _sent(battler: WgBattler, hp: int) -> WgBattleEvent:
	var sent := WgBattleEvent.of(&"send_out", battler)
	sent.values = {"position": battler.position, "hp": hp}
	return sent


## Ally Switch, as the reference's: the picture at `from`, `battler`'s,
## blurs into `other`'s, then the one at `to` into `battler`'s. Each bar
## shows its place's Pokémon at once.
## Why: Better than the reference: its bars keep the Pokémon each showed
## until their next change; here each shows the Pokémon at its place.
static func _ally_switch(
	screen: WgBattleScreen, battler: WgBattler, other: WgBattler, from: int, to: int
) -> void:
	# Each at the HP its bar showed, not as it is once the turn is over.
	var hps := {
		battler: _ScreenBars.hp_shown(screen, battler),
		other: _ScreenBars.hp_shown(screen, other),
	}
	screen._shown[from] = other
	screen._shown[to] = battler
	for slot: int in [from, to]:
		var bar := screen._bar(slot)
		var shown := screen._shown[slot]
		if bar != null and shown.is_alive():
			bar.show_battler(shown, hps[shown], screen._looks.get(shown, {}))
		elif bar != null:
			bar.shown = false
	await mosaic(screen, from, other)
	await mosaic(screen, to, battler)
	for slot: int in [from, to]:
		var sprite := screen._picture(slot)
		if sprite != null:
			sprite.visible = screen._shown[slot].is_alive()


## The picture at `slot` blurring in blocks into `battler`'s (Ally Switch).
static func mosaic(screen: WgBattleScreen, slot: int, battler: WgBattler) -> void:
	var sprite := screen._picture(slot)
	if sprite == null:
		return
	var kept := sprite.material
	var blur := kept as ShaderMaterial
	if blur == null:
		blur = ShaderMaterial.new()
		blur.shader = screen.TINT_SHADER
		sprite.material = blur
	await screen._animate(MOSAIC_TIME, _blocks.bind(sprite, blur, 1.0, MOSAIC))
	screen._set_picture(slot, screen._textures.get(battler))
	sprite.position = screen._anchor(slot)
	await screen._animate(MOSAIC_TIME, _blocks.bind(sprite, blur, MOSAIC, 1.0))
	blur.set_shader_parameter(&"mosaic", 1.0)
	sprite.material = kept


## `blur`'s blocks `t` of the way from `first` to `last` pixels, over
## `sprite`'s frame.
static func _blocks(
	t: float, sprite: Sprite2D, blur: ShaderMaterial, first: float, last: float
) -> void:
	var cells := Vector2(sprite.hframes, sprite.vframes)
	var corner := Vector2(sprite.frame_coords) / cells
	var area := Rect2(corner, Vector2.ONE / cells)
	blur.set_shader_parameter(
		&"area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y)
	)
	blur.set_shader_parameter(&"mosaic", lerpf(first, last, t))
