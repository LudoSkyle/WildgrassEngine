## An RPG Maker animation played once on a character of the map (feature
## 48, RPG Maker's Show Animation): a `WgBattleAnimation`'s cells drawn over
## the map, on the character's picture or at the screen's point, its
## sounds and flashes. A child of the character, drawn in the map's
## coordinates over every character; moved on by the overlays' clock
## (`step()`), freed once it and its flashes ended. Not saved.
extends Node2D

const _Animation := preload("res://addons/wildgrass/battle/battle_animation.gd")
const _Cells := preload("res://addons/wildgrass/battle/battle_animation_cells.gd")
const _TINT := preload("res://addons/wildgrass/battle/tint_blend.gdshader")
## The cells an animation draws at most at once: the reference's 16.
const CELLS := 16
## A screen cell's point stands this far over the screen's bottom: the
## reference's 80, and its 24 more.
const SCREEN_LIFT := 104.0
## Over every character of the map.
const Z := 1000
const EPSILON := 0.0001

var animation: WgBattleAnimation
var walker: WgWalker
## Its sounds and screen flashes; null for none.
var audio: WgAudioService
var screen: WgScreenService
## The game's screen, in game pixels: where a screen cell stands.
var screen_size := Vector2(320, 240)

var _cells: _Cells
var _sprites: Array[Sprite2D] = []
var _played := 0.0
var _shown := -1
## The character's flash or hiding under way: its kind, colour, length and
## time left.
var _flash := {}
var _kept_material: Material


func _init(
	played: WgBattleAnimation, on: WgWalker, cells: _Cells, sounds: WgAudioService = null
) -> void:
	animation = played
	walker = on
	audio = sounds
	_cells = cells
	name = "Animation"
	top_level = true
	z_as_relative = false
	z_index = Z
	for _cell in CELLS:
		var sprite := Sprite2D.new()
		sprite.visible = false
		sprite.region_enabled = true
		add_child(sprite)
		_sprites.append(sprite)


## Moves it on by `seconds`: the frames reached shown, their timings
## played. False once it and its flashes ended, and it is freed.
func step(seconds: float) -> bool:
	_played += seconds
	var frame := mini(int(_played * animation.fps + EPSILON), animation.frames.size())
	while _shown < frame and _shown < animation.frames.size() - 1:
		_shown += 1
		_show(_shown)
	_step_flash(seconds)
	var over := _played >= animation.length() - EPSILON
	if over:
		for sprite in _sprites:
			sprite.visible = false
	if over and _flash.is_empty():
		stop()
		return false
	return true


## Ends it now: its cells hidden, the character as it was, freed.
func stop() -> void:
	if not _flash.is_empty():
		_flash["left"] = 0.0
		_step_flash(0.0)
	queue_free()


## Where a cell of `focus` at `offset` stands, in the map's coordinates: on
## the character's picture (its centre, an eighth of its height up or down
## by the animation's anchor), or at the screen's point.
func point_of(focus: int, offset: Vector2) -> Vector2:
	if focus == WgBattleAnimation.Focus.SCREEN:
		var at := Vector2(screen_size.x / 2.0, screen_size.y - SCREEN_LIFT) + offset
		return walker.get_canvas_transform().affine_inverse() * at
	var picture := _picture()
	var centre := walker.global_position
	var height := 0.0
	var texture := _frame(picture)
	if texture != null:
		var size := texture.get_size()
		var corner := picture.offset - (size / 2.0 if picture.centered else Vector2.ZERO)
		centre = picture.global_transform * (corner + size / 2.0)
		height = size.y * absf(picture.global_scale.y)
	if animation.anchor == WgBattleAnimation.Anchor.TOP:
		centre.y -= height / 8.0
	elif animation.anchor == WgBattleAnimation.Anchor.BOTTOM:
		centre.y += height / 8.0
	return centre + offset


func _show(frame: int) -> void:
	var cells := animation.frames[frame]
	var used := 0
	for cell in animation.cells_in(frame):
		var numbers := cells.slice(
			cell * _Animation.CELL_FIELDS, (cell + 1) * _Animation.CELL_FIELDS
		)
		# A battle's Pokémon picture cell has no picture on the map.
		if int(numbers[_Animation.PATTERN]) < 0 or used >= CELLS:
			continue
		var offset := Vector2(numbers[_Animation.X], numbers[_Animation.Y])
		var at := point_of(int(numbers[_Animation.FOCUS]), offset)
		_cells.draw(
			animation,
			numbers,
			_sprites[used],
			at,
			float(numbers[_Animation.ANGLE]),
			numbers[_Animation.MIRROR] >= 0.5
		)
		used += 1
	for left in range(used, CELLS):
		_sprites[left].visible = false
	for timing: Dictionary in animation.timings:
		if int(timing.get("frame", -1)) == frame:
			_time(timing)


## A timing: its sound, its flash of the screen or of the character, or the
## character hidden.
func _time(timing: Dictionary) -> void:
	var sound_name := str(timing.get("sound", ""))
	if audio != null and not sound_name.is_empty():
		audio.effect(
			StringName(sound_name),
			float(timing.get("volume", 1.0)),
			float(timing.get("pitch", 1.0))
		)
	var seconds := float(timing.get("seconds", 0.0))
	var color: Color = timing.get("color", Color.WHITE)
	var kind := str(timing.get("flash", ""))
	if kind == "screen":
		if screen != null and seconds > 0.0:
			screen.flash(color, seconds)
	elif kind in ["picture", "hide"] and seconds > 0.0:
		_end_flash()
		_flash = {"kind": kind, "color": color, "seconds": seconds, "left": seconds}
		var picture := _picture()
		if picture == null:
			pass
		elif kind == "hide":
			picture.visible = false
		else:
			_kept_material = picture.material
			var tinted := ShaderMaterial.new()
			tinted.shader = _TINT
			picture.material = tinted
		_step_flash(0.0)


func _step_flash(seconds: float) -> void:
	if _flash.is_empty():
		return
	_flash["left"] = maxf(float(_flash["left"]) - seconds, 0.0)
	var picture := _picture()
	if _flash["kind"] == "picture" and picture != null and picture.material is ShaderMaterial:
		var color: Color = _flash["color"]
		var share := float(_flash["left"]) / float(_flash["seconds"])
		(picture.material as ShaderMaterial).set_shader_parameter(
			&"tint", Color(color, color.a * share)
		)
	if float(_flash["left"]) <= EPSILON:
		_end_flash()


## The character back as it was.
func _end_flash() -> void:
	if _flash.is_empty():
		return
	var picture := _picture()
	if picture != null and _flash["kind"] == "hide":
		picture.visible = true
	elif picture != null:
		picture.material = _kept_material
	_flash = {}
	_kept_material = null


func _picture() -> AnimatedSprite2D:
	if not is_instance_valid(walker):
		return null
	return walker.get_node_or_null(walker.sprite) as AnimatedSprite2D


## The frame `picture` shows; null for none.
static func _frame(picture: AnimatedSprite2D) -> Texture2D:
	if picture == null or picture.sprite_frames == null:
		return null
	if not picture.sprite_frames.has_animation(picture.animation):
		return null
	if picture.frame >= picture.sprite_frames.get_frame_count(picture.animation):
		return null
	return picture.sprite_frames.get_frame_texture(picture.animation, picture.frame)
