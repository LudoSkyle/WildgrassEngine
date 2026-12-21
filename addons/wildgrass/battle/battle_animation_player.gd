## Plays battle animations on the battle screen (feature 47): a
## `WgBattleAnimation` (a sheet's too) on its sprites, made at the battle's
## first animation and kept for the next ones, or a `WgBattleAnimationScene`
## instanced for its play; on the user, or on each target together, on the
## screen's clock. Held by the screen (`battle_screen_animation.gd`), the
## screen held weakly.
extends RefCounted

const _Animation := preload("res://addons/wildgrass/battle/battle_animation.gd")
## The cells a part plays at most at once: the reference's 16.
const CELLS := 16
## The screen's point of a `SCREEN` cell, as the reference's, and the
## point it is turned through for a foe's Pokémon: the reference's turn
## (220 - y), its lift of 24 counted once, not again after the turn (on the
## player's picture, not 48 pixels over it).
const SCREEN_POINT := Vector2(160, 136)
const SCREEN_TURN := Vector2(160, 110)
## The screen's point a `SCREEN` picture cell puts a picture's foot at, by
## its offset, as the reference's.
const PICTURE_POINT := Vector2(160, 160)
## The hue turned by the reference's shader, in YIQ.
const HUE_SHADER := """shader_type canvas_item;
render_mode %s;
uniform float hue = 0.0;
void fragment() {
	vec4 colour = texture(TEXTURE, UV);
	float y = dot(colour.rgb, vec3(0.299, 0.587, 0.114));
	float i = dot(colour.rgb, vec3(0.596, -0.275, -0.321));
	float q = dot(colour.rgb, vec3(0.212, -0.523, 0.311));
	float angle = atan(q, i) + hue;
	float chroma = sqrt(i * i + q * q);
	i = chroma * cos(angle);
	q = chroma * sin(angle);
	colour.rgb = vec3(
		dot(vec3(y, i, q), vec3(1.0, 0.956, 0.621)),
		dot(vec3(y, i, q), vec3(1.0, -0.272, -0.647)),
		dot(vec3(y, i, q), vec3(1.0, -1.107, 1.704)));
	COLOR = colour * COLOR;
}
"""
const _MODES: Array[String] = ["blend_mix", "blend_add", "blend_sub"]

## The node the animations are drawn in, over the pictures.
var layer: Node2D
## The sprites made, reused by every animation of the battle.
var sprites: Array[Sprite2D] = []

var _screen: WeakRef
## The blending materials, and the hue ones by sheet, hue and blending.
var _blends: Array[Material] = [null, null, null]
var _hues: Dictionary[String, ShaderMaterial] = {}
var _hue_shaders: Array[Shader] = [null, null, null]
## The screen's flash over all, made at its first flash.
var _flash: ColorRect


func _init(screen: WgBattleScreen) -> void:
	_screen = weakref(screen)


## Plays `animation` on `user` (`on_user`, with `targets`' first as its
## target) or on each of `targets` together; done at its end. Turned for a
## foe's by its `reverse`, unless `as_drawn` (a status's, a stat's…).
func play(
	animation: WgBattleAnimation,
	user: WgBattler,
	targets: Array[WgBattler],
	on_user: bool,
	as_drawn := false
) -> void:
	var screen := _screen.get_ref() as WgBattleScreen
	if screen == null or animation == null or animation.frames.is_empty():
		return
	var plays := _plays(screen, user, targets, on_user)
	_prepare(screen, plays.size())
	var foe := user.side == 1 and not as_drawn
	var passed := 0.0
	var shown := -1
	while not screen.is_freed():
		var frame := mini(int(passed * animation.fps + 0.0001), animation.frames.size())
		while shown < frame and shown < animation.frames.size() - 1:
			shown += 1
			for at in plays.size():
				_show(screen, animation, shown, plays[at], at, foe)
		if passed >= animation.length() - screen.EPSILON:
			break
		passed += await screen._await(screen.ticked, 0.0)
	_end(plays)


## Plays `scene` on `user` (`on_user`) or on each of `targets` together;
## done once every instance ended. Started as a foe's for a foe's, unless
## `as_drawn`.
func play_scene(
	scene: PackedScene, user: WgBattler, targets: Array[WgBattler], on_user: bool, as_drawn := false
) -> void:
	var screen := _screen.get_ref() as WgBattleScreen
	if screen == null or scene == null:
		return
	var plays := _plays(screen, user, targets, on_user)
	_prepare(screen, 0)
	var made: Array[WgBattleAnimationScene] = []
	for at in plays.size():
		var instance := scene.instantiate() as WgBattleAnimationScene
		if instance == null:
			continue
		instance.sounded.connect(_sound)
		instance.flashed.connect(_flash_screen)
		layer.add_child(instance)
		var user_part := instance.get_node_or_null(^"User") as CanvasItem
		if user_part != null and at > 0:
			user_part.visible = false
		instance.start(user.side == 1 and not as_drawn)
		made.append(instance)
		_place(screen, instance, plays[at], at == 0)
	while not screen.is_freed() and not made.all(_done):
		var seconds: float = await screen._await(screen.ticked, 0.0)
		for at in made.size():
			made[at].step(seconds)
			_place(screen, made[at], plays[at], at == 0)
	_end(plays)
	for instance in made:
		instance.queue_free()


## Each play: `{"on": the Pokémon it plays on, "user", "target", "alone":
## whether it is the only play, "rest": its pictures as they were}`.
static func _plays(
	screen: WgBattleScreen, user: WgBattler, targets: Array[WgBattler], on_user: bool
) -> Array[Dictionary]:
	var plays: Array[Dictionary] = []
	var first: WgBattler = targets[0] if not targets.is_empty() else user
	var played_on: Array[WgBattler] = targets
	if on_user:
		played_on = [first]
	for target in played_on:
		plays.append(
			{
				"on": user if on_user else target,
				"user": user,
				"target": target,
				"alone": played_on.size() == 1
			}
		)
	for play_of in plays:
		var rest := {}
		for battler: WgBattler in [play_of["user"], play_of["target"]]:
			var sprite := screen._picture(screen._slot_of(battler))
			if sprite != null and not rest.has(sprite):
				rest[sprite] = [
					sprite.position, sprite.scale, sprite.modulate, sprite.visible, sprite.material
				]
		play_of["rest"] = rest
	return plays


## Makes the layer over the pictures and the sprites `plays` need.
func _prepare(screen: WgBattleScreen, plays: int) -> void:
	if layer == null:
		layer = Node2D.new()
		layer.name = "Animations"
		screen.add_child(layer)
		var after := -1
		for slot in screen.pictures.size():
			var sprite := screen._picture(slot)
			if sprite != null and sprite.get_parent() == screen:
				after = maxi(after, sprite.get_index())
		screen.move_child(layer, after + 1)
	while sprites.size() < plays * CELLS:
		var sprite := Sprite2D.new()
		sprite.visible = false
		sprite.region_enabled = true
		layer.add_child(sprite)
		sprites.append(sprite)


## Shows frame `frame` of `animation` for play `at`.
func _show(
	screen: WgBattleScreen,
	animation: WgBattleAnimation,
	frame: int,
	play_of: Dictionary,
	at: int,
	foe: bool
) -> void:
	var cells := animation.frames[frame]
	var count := animation.cells_in(frame)
	var used := 0
	_rest(play_of)
	for cell in count:
		var numbers := cells.slice(
			cell * _Animation.CELL_FIELDS, (cell + 1) * _Animation.CELL_FIELDS
		)
		var pattern := int(numbers[_Animation.PATTERN])
		if pattern == _Animation.USER_PICTURE or pattern == _Animation.TARGET_PICTURE:
			_move_picture(screen, animation, numbers, play_of, foe)
			continue
		# The screen's cells are drawn once, whatever the targets.
		if (
			used >= CELLS
			or (at > 0 and int(numbers[_Animation.FOCUS]) == WgBattleAnimation.Focus.SCREEN)
		):
			continue
		var sprite := sprites[at * CELLS + used]
		used += 1
		_draw_cell(screen, animation, numbers, sprite, play_of, foe)
	for left in range(used, CELLS):
		sprites[at * CELLS + left].visible = false
	for timing: Dictionary in animation.timings:
		if int(timing.get("frame", -1)) == frame:
			_time(screen, timing, play_of, at == 0)


## One cell on `sprite`: its region, place, zoom, angle, mirror, opacity
## and blending.
func _draw_cell(
	screen: WgBattleScreen,
	animation: WgBattleAnimation,
	numbers: PackedFloat32Array,
	sprite: Sprite2D,
	play_of: Dictionary,
	foe: bool
) -> void:
	var region := animation.region_of(int(numbers[_Animation.PATTERN]))
	if not region.has_area():
		sprite.visible = false
		return
	var focus := int(numbers[_Animation.FOCUS])
	var offset := Vector2(numbers[_Animation.X], numbers[_Animation.Y])
	var angle := float(numbers[_Animation.ANGLE])
	var mirrored := numbers[_Animation.MIRROR] >= 0.5
	var turned := foe and animation.reverse != WgBattleAnimation.Reverse.NEVER
	if turned and focus != WgBattleAnimation.Focus.BETWEEN:
		# On a picture its offset turns; on the screen the point turns
		# through `SCREEN_TURN` (`_point()`).
		if focus != WgBattleAnimation.Focus.SCREEN:
			offset = -offset
		if animation.reverse == WgBattleAnimation.Reverse.TURN_CELLS:
			angle += 180.0
		elif animation.reverse == WgBattleAnimation.Reverse.MIRROR:
			mirrored = not mirrored
	sprite.texture = animation.sheet
	sprite.region_rect = region
	sprite.position = _point(screen, animation, focus, offset, play_of, turned)
	sprite.scale = Vector2(numbers[_Animation.ZOOM_X], numbers[_Animation.ZOOM_Y])
	if (
		animation.anchor == WgBattleAnimation.Anchor.FOOT
		and focus <= WgBattleAnimation.Focus.TARGET
	):
		# Its bottom on the picture's.
		sprite.position.y -= region.size.y * absf(sprite.scale.y) / 2.0
	sprite.rotation_degrees = -angle
	sprite.flip_h = mirrored
	sprite.modulate = Color(1, 1, 1, clampf(numbers[_Animation.OPACITY], 0.0, 1.0))
	sprite.material = _material(animation, int(numbers[_Animation.BLEND]))
	sprite.visible = true


## Where a cell of `focus` at `offset` stands on the screen.
static func _point(
	screen: WgBattleScreen,
	animation: WgBattleAnimation,
	focus: int,
	offset: Vector2,
	play_of: Dictionary,
	turned: bool
) -> Vector2:
	match focus:
		WgBattleAnimation.Focus.USER, WgBattleAnimation.Focus.TARGET:
			var battler: WgBattler = (
				play_of["user"] if focus == WgBattleAnimation.Focus.USER else play_of["target"]
			)
			return _centre(screen, battler, animation.anchor) + offset
		WgBattleAnimation.Focus.BETWEEN:
			var from := screen._anchor(screen._slot_of(play_of["user"]))
			var to := screen._anchor(screen._slot_of(play_of["target"]))
			var standard: Vector2 = screen.ANCHORS[1] - screen.ANCHORS[0]
			var real := to - from
			if standard.is_zero_approx():
				return from + offset
			# The offset carried as the standard line is onto the real one.
			var turn := real.angle() - standard.angle()
			return from + offset.rotated(turn) * (real.length() / standard.length())
	var point := SCREEN_POINT + offset
	return SCREEN_TURN * 2.0 - point if turned else point


## The centre of `battler`'s picture, an eighth of its height up or down
## by `anchor`; its bottom's middle for `FOOT`.
static func _centre(screen: WgBattleScreen, battler: WgBattler, anchor: int) -> Vector2:
	var slot := screen._slot_of(battler)
	var sprite := screen._picture(slot)
	if sprite == null or sprite.texture == null:
		return screen._anchor(slot)
	var size := sprite.texture.get_size() * sprite.scale
	var centre := sprite.position + (sprite.offset + sprite.texture.get_size() / 2.0) * sprite.scale
	if anchor == WgBattleAnimation.Anchor.FOOT:
		centre.y += size.y / 2.0
	elif anchor == WgBattleAnimation.Anchor.TOP:
		centre.y -= size.y / 8.0
	elif anchor == WgBattleAnimation.Anchor.BOTTOM:
		centre.y += size.y / 8.0
	return centre


## A `USER_PICTURE` or `TARGET_PICTURE` cell: the Pokémon's picture moved
## by its offset (turned for a foe's), zoomed, faded. Of the `SCREEN`
## focus, played on one Pokémon and not turned, its foot put at
## `PICTURE_POINT` by its offset, as the reference's; else moved from where
## it stands as that point moves from its first (turned for a foe's).
func _move_picture(
	screen: WgBattleScreen,
	animation: WgBattleAnimation,
	numbers: PackedFloat32Array,
	play_of: Dictionary,
	foe: bool
) -> void:
	var battler: WgBattler = (
		play_of["user"]
		if int(numbers[_Animation.PATTERN]) == _Animation.USER_PICTURE
		else play_of["target"]
	)
	var sprite := screen._picture(screen._slot_of(battler))
	if sprite == null or not (play_of["rest"] as Dictionary).has(sprite):
		return
	var rest: Array = play_of["rest"][sprite]
	var offset := Vector2(numbers[_Animation.X], numbers[_Animation.Y])
	var turned := foe and animation.reverse != WgBattleAnimation.Reverse.NEVER
	var on_screen := int(numbers[_Animation.FOCUS]) == WgBattleAnimation.Focus.SCREEN
	if on_screen and not turned and play_of["alone"]:
		sprite.position = PICTURE_POINT + offset
	else:
		if on_screen:
			offset -= _first_place(animation, int(numbers[_Animation.PATTERN]))
		sprite.position = (rest[0] as Vector2) + (-offset if turned else offset)
	_zoom_picture(sprite, rest, numbers)


## Zooms and fades a moved picture from how it rests.
static func _zoom_picture(sprite: Sprite2D, rest: Array, numbers: PackedFloat32Array) -> void:
	sprite.scale = (
		(rest[1] as Vector2) * Vector2(numbers[_Animation.ZOOM_X], numbers[_Animation.ZOOM_Y])
	)
	sprite.modulate.a = (rest[2] as Color).a * clampf(numbers[_Animation.OPACITY], 0.0, 1.0)


## The offset of `animation`'s first cell of `pattern`.
static func _first_place(animation: WgBattleAnimation, pattern: int) -> Vector2:
	for frame in animation.frames.size():
		var cells := animation.frames[frame]
		for cell in animation.cells_in(frame):
			var at := cell * _Animation.CELL_FIELDS
			if int(cells[at + _Animation.PATTERN]) == pattern:
				return Vector2(cells[at + _Animation.X], cells[at + _Animation.Y])
	return Vector2.ZERO


## A timing: its sound, its flash. Its sound and screen flash only on the
## `first` play, once whatever the targets.
func _time(screen: WgBattleScreen, timing: Dictionary, play_of: Dictionary, first: bool) -> void:
	var sound_name := str(timing.get("sound", ""))
	if first and not sound_name.is_empty():
		_sound(
			StringName(sound_name),
			float(timing.get("volume", 1.0)),
			float(timing.get("pitch", 1.0))
		)
	var seconds := float(timing.get("seconds", 0.0))
	var color: Color = timing.get("color", Color.WHITE)
	match str(timing.get("flash", "")):
		"screen":
			if first:
				_flash_screen(color, seconds)
		"picture":
			_flash_picture(screen, play_of["on"], color, seconds)
		"hide":
			_hide_picture(screen, play_of["on"], seconds)


func _sound(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
	var screen := _screen.get_ref() as WgBattleScreen
	if screen != null and screen.audio != null and not screen.is_freed():
		screen.audio.effect(sound_name, volume, pitch)


## The screen flashes `color`, fading in `seconds`.
func _flash_screen(color: Color, seconds: float) -> void:
	var screen := _screen.get_ref() as WgBattleScreen
	if screen == null or seconds <= 0.0:
		return
	if _flash == null:
		_flash = ColorRect.new()
		_flash.name = "Flash"
		_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash.size = screen.get_viewport_rect().size
		layer.add_child(_flash)
	_fade(screen, func(t: float) -> void: _flash.color = Color(color, color.a * (1.0 - t)), seconds)


## `battler`'s picture flashes `color`, fading in `seconds`, over its tint.
func _flash_picture(
	screen: WgBattleScreen, battler: WgBattler, color: Color, seconds: float
) -> void:
	var sprite := screen._picture(screen._slot_of(battler))
	if sprite == null or seconds <= 0.0:
		return
	var kept := sprite.material
	var flashing := ShaderMaterial.new()
	flashing.shader = screen.TINT_SHADER
	sprite.material = flashing
	var step := func(t: float) -> void:
		flashing.set_shader_parameter(&"tint", Color(color, color.a * (1.0 - t)))
		if t >= 1.0 and sprite.material == flashing:
			sprite.material = kept
	_fade(screen, step, seconds)


## `battler`'s picture hidden `seconds`.
func _hide_picture(screen: WgBattleScreen, battler: WgBattler, seconds: float) -> void:
	var sprite := screen._picture(screen._slot_of(battler))
	if sprite == null or seconds <= 0.0:
		return
	sprite.visible = false
	var step := func(t: float) -> void:
		# Back, unless it fell meanwhile.
		if t >= 1.0 and battler.is_alive():
			sprite.visible = true
	_fade(screen, step, seconds)


## Calls `step` with 0 to 1 over `seconds` of the screen's clock, apart
## from the animation's own end.
func _fade(screen: WgBattleScreen, step: Callable, seconds: float) -> void:
	await screen._animate(seconds, step)


## A scene's places and pictures this tick.
func _place(
	screen: WgBattleScreen, instance: WgBattleAnimationScene, play_of: Dictionary, first: bool
) -> void:
	var from := screen._anchor(screen._slot_of(play_of["user"]))
	var to := screen._anchor(screen._slot_of(play_of["target"]))
	for part: Array in [
		[^"User", from], [^"Target", to], [^"Between", from.lerp(to, instance.between)]
	]:
		var node := instance.get_node_or_null(part[0] as NodePath) as Node2D
		if node != null:
			node.position = part[1]
	if first:
		_apply(screen, play_of, play_of["user"], instance, "user_")
	_apply(screen, play_of, play_of["target"], instance, "target_")


## A scene's `prefix` properties on `battler`'s picture.
func _apply(
	screen: WgBattleScreen,
	play_of: Dictionary,
	battler: WgBattler,
	instance: WgBattleAnimationScene,
	prefix: String
) -> void:
	var sprite := screen._picture(screen._slot_of(battler))
	if sprite == null or not (play_of["rest"] as Dictionary).has(sprite):
		return
	var rest: Array = play_of["rest"][sprite]
	var user := prefix == "user_"
	sprite.position = (
		(rest[0] as Vector2) + (instance.user_offset if user else instance.target_offset)
	)
	sprite.scale = (rest[1] as Vector2) * (instance.user_scale if user else instance.target_scale)
	sprite.modulate = (
		(rest[2] as Color) * (instance.user_modulate if user else instance.target_modulate)
	)
	sprite.visible = bool(rest[3]) and (instance.user_visible if user else instance.target_visible)
	var flash: Color = instance.user_flash if user else instance.target_flash
	if flash.a > 0.0 or sprite.material is ShaderMaterial:
		if not sprite.material is ShaderMaterial:
			var flashing := ShaderMaterial.new()
			flashing.shader = screen.TINT_SHADER
			sprite.material = flashing
		(sprite.material as ShaderMaterial).set_shader_parameter(&"tint", flash)


## The pictures put back at each frame, before its cells move them.
static func _rest(play_of: Dictionary) -> void:
	for sprite: Sprite2D in play_of["rest"]:
		var rest: Array = play_of["rest"][sprite]
		sprite.position = rest[0]
		sprite.scale = rest[1]
		sprite.modulate.a = (rest[2] as Color).a


## The sprites hidden and the pictures as they were.
func _end(plays: Array[Dictionary]) -> void:
	for sprite in sprites:
		sprite.visible = false
	for play_of in plays:
		for sprite: Sprite2D in play_of["rest"]:
			var rest: Array = play_of["rest"][sprite]
			sprite.position = rest[0]
			sprite.scale = rest[1]
			sprite.modulate = rest[2]
			sprite.visible = rest[3]
			sprite.material = rest[4]


## The material of `blend` with the animation's hue, made once.
func _material(animation: WgBattleAnimation, blend: int) -> Material:
	blend = blend if blend >= 0 and blend < 3 else WgBattleAnimation.Blend.NORMAL
	if animation.hue % 360 == 0:
		if blend == WgBattleAnimation.Blend.NORMAL:
			return null
		if _blends[blend] == null:
			var blending := CanvasItemMaterial.new()
			blending.blend_mode = (
				CanvasItemMaterial.BLEND_MODE_ADD
				if blend == WgBattleAnimation.Blend.ADD
				else CanvasItemMaterial.BLEND_MODE_SUB
			)
			_blends[blend] = blending
		return _blends[blend]
	var key := "%s|%d|%d" % [animation.sheet.get_rid().get_id(), animation.hue, blend]
	if not _hues.has(key):
		if _hue_shaders[blend] == null:
			var shader := Shader.new()
			shader.code = HUE_SHADER % _MODES[blend]
			_hue_shaders[blend] = shader
		var hued := ShaderMaterial.new()
		hued.shader = _hue_shaders[blend]
		hued.set_shader_parameter(&"hue", deg_to_rad(360 - animation.hue))
		_hues[key] = hued
	return _hues[key]


static func _done(instance: WgBattleAnimationScene) -> bool:
	return instance.is_done()
