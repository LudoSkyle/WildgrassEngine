## The Pokémon's pictures on the battle screen (feature 33): a status's
## tint, going and coming back; a form changed in battle, a Mega
## Evolution's with its sound and cry (step 11). Each takes the screen.
extends RefCounted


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
## and its cry after.
static func change_form(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var battler := event.battler
	if event.what == &"mega":
		screen._sound(&"mega_evolve")
	show_form(screen, battler)
	if event.what == &"mega":
		screen._cry(battler)


## `battler`'s picture of its form, shown at once if it is on the field.
static func show_form(screen: WgBattleScreen, battler: WgBattler) -> void:
	screen._textures[battler] = battler.picture(&"back" if battler.side == 0 else &"front")
	var slot := screen._shown.find(battler)
	if slot >= 0:
		screen._set_picture(slot, screen._textures[battler])
