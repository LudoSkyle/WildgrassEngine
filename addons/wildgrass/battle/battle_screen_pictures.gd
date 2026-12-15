## The Pokémon's pictures on the battle screen (feature 33): a status's
## tint, going and coming back; a form changed in battle, a Mega
## Evolution's with its sound and cry (step 11); two changing places. Each
## takes the screen.
extends RefCounted

const _ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")


## The status tint of each Pokémon shown, going and coming back.
static func tint_pictures(screen: WgBattleScreen) -> void:
	for slot in screen._shown.size():
		var battler := screen._shown[slot]
		var sprite := screen._picture(slot)
		if sprite == null:
			continue
		if battler == null or not sprite.visible or sprite.modulate == Color.BLACK:
			if sprite.material is ShaderMaterial:
				(sprite.material as ShaderMaterial).set_shader_parameter(&"tint", Color(0, 0, 0, 0))
			continue
		var tint: Color = screen.tints.get(battler.status, Color.WHITE)
		var wave := (1.0 - cos(TAU * screen.clock / screen.TINT_LOOP)) / 2.0
		var strength := (
			lerpf(float(screen.tint_lows.get(battler.status, 0.0)), 1.0, wave)
			if screen.tints.has(battler.status)
			else 0.0
		)
		if screen.tint_blend:
			if not sprite.material is ShaderMaterial:
				var blending := ShaderMaterial.new()
				blending.shader = screen.TINT_SHADER
				sprite.material = blending
			tint.a *= strength
			(sprite.material as ShaderMaterial).set_shader_parameter(&"tint", tint)
			continue
		var alpha := sprite.modulate.a
		sprite.modulate = Color.WHITE.lerp(tint, strength)
		sprite.modulate.a = alpha


## A battler's form changed (`event`, a `form` event): its new picture; a
## Mega Evolution's (`what` `mega`, step 11) sounds `mega_evolve` first,
## and its cry after. A doll's (`what` `substitute`, Substitute) shows the
## doll instead, and `what` `own` its own again.
static func change_form(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var battler := event.battler
	if event.what == &"mega":
		screen._sound(&"mega_evolve")
	show_form(screen, battler, event.what == &"substitute")
	if event.what == &"mega":
		screen._cry(battler)


## `battler`'s picture of its form, or its doll's (`doll`), shown at once
## if it is on the field.
static func show_form(screen: WgBattleScreen, battler: WgBattler, doll := false) -> void:
	screen._textures[battler] = picture(screen, battler, doll)
	var slot := screen._shown.find(battler)
	if slot >= 0:
		screen._set_picture(slot, screen._textures[battler])


## `battler`'s picture on `screen`: its form's, from behind on the
## player's side; with `doll`, the battle's doll (Substitute,
## `WgBattleSetup.substitute_front` or `_back`), its own if none.
static func picture(screen: WgBattleScreen, battler: WgBattler, doll := false) -> Texture2D:
	var back := battler.side == 0
	if doll:
		var setup := screen.battle.setup
		var shown := setup.substitute_back if back else setup.substitute_front
		if shown != null:
			return shown
	return battler.picture(&"back" if back else &"front")


## Two Pokémon of a side changed places (a `swap` event: Ally Switch, a
## triple's Shift): each picture and bar at once at the other's slot; one
## alone, to its new place's slot.
static func swap(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var battler := event.battler
	var other: WgBattler = event.values.get("other")
	var from := screen._shown.find(battler)
	var to := screen._shown.find(other) if other != null else -1
	if to < 0:
		to = _ScreenPlaces.slot(screen, battler.side, battler.position)
	if from < 0 or to == from:
		return
	screen._shown[from] = other
	screen._shown[to] = battler
	for slot: int in [from, to]:
		var shown := screen._shown[slot]
		var sprite := screen._picture(slot)
		if sprite != null:
			sprite.visible = shown != null and shown.is_alive()
			sprite.position = screen._anchor(slot)
		screen._set_picture(slot, screen._textures.get(shown) if shown != null else null)
		var bar := screen._bar(slot)
		if bar != null and shown != null and shown.is_alive():
			bar.show_battler(shown)
		elif bar != null:
			bar.shown = false
