## How a walker is drawn: its sprite's animation for what it does, a cell of
## its sheet shown, a pose, the jump's lift and its shadow. Static: each
## function takes the walker first.
extends RefCounted

## A blended sprite's own material, in a list (it may have none).
const OWN_MATERIAL := &"wildgrass_own_material"

const _WalkerGround := preload("res://addons/wildgrass/walking/walker_ground.gd")


## Finds its `sprite` and `shadow` nodes, their rest places kept, the shadow
## hidden.
static func find_nodes(walker: WgWalker) -> void:
	walker._sprite = walker.get_node_or_null(walker.sprite) as AnimatedSprite2D
	if walker._sprite != null:
		walker._sprite_rest = walker._sprite.position
	walker._shadow = walker.get_node_or_null(walker.shadow) as CanvasItem
	if walker._shadow != null:
		walker._shadow.hide()
		if walker._shadow is Node2D:
			walker._shadow_rest = (walker._shadow as Node2D).position


## How far what it shows is moved from its rest (`lifted`).
static func lifted(walker: WgWalker) -> Vector2:
	var height := 0.0
	if walker.is_jumping:
		height = (
			(
				walker._jump_height
				if walker._jump_height > 0.0
				else walker.walkers.movement().jump_height
			)
			* 4.0
			* walker._progress
			* (1.0 - walker._progress)
		)
	return walker.look_offset + walker.bob_offset - Vector2(0.0, height + side_lift(walker))


## How high side slopes lift what it shows, in pixels: from its cell's
## lift to its landing's as the step goes (`slope_lift`), kept per step.
static func side_lift(walker: WgWalker) -> float:
	if walker.walkers == null or walker.walkers.tiles == null:
		return 0.0
	var to := walker._to_cell if walker.is_moving else walker._cell
	var kept := walker._side_lift
	if kept.size() != 4 or kept[0] != walker._cell or kept[1] != to:
		kept = [
			walker._cell,
			to,
			_WalkerGround.slope_lift(walker, walker._cell),
			_WalkerGround.slope_lift(walker, to),
		]
		walker._side_lift = kept
	var cells := lerpf(kept[2], kept[3], walker._progress if walker.is_moving else 1.0)
	return cells * walker.walkers.tiles.tile_size()


## True if its own `Shadow` may show: it casts one, it is not hidden by a
## script, it neither swims nor sinks in a swamp, it wears no other (the
## `movement` config's, `WgWornShadow`).
static func shadow_may_show(walker: WgWalker) -> bool:
	return (
		walker.casts_shadow
		and walker.shadow_shown
		and not walker.swims
		and walker.swamp == 0
		and not walker.has_node(^"WornShadow")
	)


## Shows its own `Shadow` as a jump starts, if it may show.
static func show_shadow(walker: WgWalker) -> void:
	if walker._shadow != null and shadow_may_show(walker):
		walker._shadow.show()


## Raises the sprite along the jump's arc; shows the shadow while in the air.
static func lift(walker: WgWalker) -> void:
	if walker._sprite != null:
		walker._sprite.position = walker._sprite_rest + walker.lifted
	var shown := walker._shadow
	if shown != null:
		if shown is Node2D:
			(shown as Node2D).position = (
				walker._shadow_rest + walker.shadow_offset - Vector2(0.0, side_lift(walker))
			)
		if not walker.is_jumping or not shadow_may_show(walker):
			shown.hide()


## Shows `pose` (none: nothing changes) in place of its sheet, its own sheet
## and the way it faced kept for `end_pose`.
static func start_pose(walker: WgWalker, pose: Texture2D) -> void:
	var shown := walker._sprite as WgCharacterSprite
	if pose != null and shown != null:
		walker._before_pose = {"sheet": shown.sheet, "facing": walker.facing}
		shown.sheet = pose


## A pose ended: its own sheet and the way it faced back.
static func end_pose(walker: WgWalker) -> void:
	if walker._before_pose.is_empty():
		return
	var before := walker._before_pose
	walker._before_pose = {}
	var shown := walker._sprite as WgCharacterSprite
	if shown != null:
		shown.sheet = before["sheet"]
	walker.facing = before["facing"]


## Plays the animation of what it does: a sheet animation's cell, a jump, a
## walk or a run, a push, a turn, or standing, facing its way.
static func animate(walker: WgWalker) -> void:
	var sprite := walker._sprite
	if sprite == null or sprite.sprite_frames == null:
		return
	var sheet := walker._sheet_animation
	if sheet.is_running():
		show_cell(walker, sheet.cell)
		return
	if sheet.held_cell.x >= 0:
		if not walker.is_moving and not walker.is_jumping:
			show_cell(walker, sheet.held_cell)
			return
		sheet.held_cell = Vector2i(-1, -1)
	var state := "idle"
	if walker.is_jumping:
		state = "jump"
	elif walker.is_moving and walker.walk_animation:
		state = "run" if walker.is_running else "walk"
	elif walker._pushing:
		state = "walk"
	elif walker._turning:
		state = "turn"
	if walker.always_stepping and state != "jump":
		walker._turning = false
		state = "walk"
	state = str(walker.walkers.hooks.filter(&"walker_animation", state, [walker]))
	var suffix := "_" + WgWalker.DIRECTION_NAMES[walker.facing]
	var frames := sprite.sprite_frames
	if state == "turn":
		var turn_name := "turn" + suffix
		if (
			frames.has_animation(turn_name)
			and not (sprite.animation == turn_name and not sprite.is_playing())
		):
			_play(walker, turn_name, 1.0)
			return
		walker._turning = false
		state = "idle"
	var stepping := walker.is_moving and not walker.always_stepping
	if frames.has_animation(state + suffix):
		var scale := 1.0
		if stepping:
			var movement := walker.walkers.movement()
			scale = _cadence(
				walker,
				state + suffix,
				_legs_pace(walker) / (movement.run_pace if state == "run" else movement.walk_pace)
			)
		_play(walker, state + suffix, scale)
	elif state == "idle":
		if frames.has_animation("walk" + suffix):
			sprite.animation = "walk" + suffix
			sprite.frame = 0
			sprite.pause()
	elif frames.has_animation("walk" + suffix):
		_play(
			walker,
			"walk" + suffix,
			(
				_cadence(
					walker,
					"walk" + suffix,
					_legs_pace(walker) / walker.walkers.movement().walk_pace
				)
				if stepping
				else 1.0
			)
		)
	if walker._legs_still():
		sprite.pause()


## Shows `sheet_cell` from now: it faces its row.
static func show_sheet_cell(walker: WgWalker, sheet_cell: Vector2i) -> void:
	var direction := _row_direction(walker, sheet_cell.y)
	if direction != Vector2i.ZERO:
		walker.facing = direction
	if walker.is_node_ready() and walker._sprite != null and walker._sprite.sprite_frames != null:
		show_cell(walker, sheet_cell)


## Shows column `sheet_cell.x` of its walk facing its row's way.
static func show_cell(walker: WgWalker, sheet_cell: Vector2i) -> void:
	var direction := _row_direction(walker, sheet_cell.y)
	var walk := (
		"walk_"
		+ WgWalker.DIRECTION_NAMES[direction if direction != Vector2i.ZERO else walker.facing]
	)
	var sprite := walker._sprite
	if (
		sprite.sprite_frames.has_animation(walk)
		and sheet_cell.x < sprite.sprite_frames.get_frame_count(walk)
	):
		sprite.animation = walk
		sprite.frame = sheet_cell.x
		sprite.pause()


## The direction of row `row` of its sheet, or zero.
static func _row_direction(walker: WgWalker, row: int) -> Vector2i:
	var rows: Array[String] = ["down", "left", "right", "up"]
	if walker._sprite is WgCharacterSprite:
		rows = (walker._sprite as WgCharacterSprite).rows_order
	if row < 0 or row >= rows.size():
		return Vector2i.ZERO
	return (
		WgWalker.DIRECTION_NAMES.find_key(rows[row])
		if WgWalker.DIRECTION_NAMES.values().has(rows[row])
		else Vector2i.ZERO
	)


## The pace its legs keep: in a swamp, the one it would have out of it, as
## the reference's, whose drawings go by the walker's own speed.
static func _legs_pace(walker: WgWalker) -> float:
	return walker._stride_pace if walker.swamp > 0 and walker._stride_pace > 0.0 else walker._pace


## The speed `animation_name` plays at while moving: the movement config's
## cadence at its pace, else `scale` (the pace's ratio to the walk's).
static func _cadence(walker: WgWalker, animation_name: String, scale: float) -> float:
	var drawings := walker.walkers.movement().drawings_at(_legs_pace(walker))
	var own := walker._sprite.sprite_frames.get_animation_speed(animation_name)
	return drawings / own if drawings > 0.0 and own > 0.0 else scale


## Plays `animation_name` at `speed`. A step's animation (walk, run)
## started from rest starts on a foot, the other one than last time, not on
## the standing drawing the cycle begins with: the reference's character
## stands still a moment at each step's start, as if it slid. One started
## while another step's plays (a turn, walk to run) goes on where it was.
static func _play(walker: WgWalker, animation_name: String, speed: float) -> void:
	var sprite := walker._sprite
	sprite.speed_scale = speed
	if sprite.animation == animation_name and sprite.is_playing():
		return
	var was_stepping := sprite.is_playing() and _is_step(sprite.animation)
	var kept_frame := sprite.frame
	var kept_progress := sprite.frame_progress
	sprite.play(animation_name)
	var count := sprite.sprite_frames.get_frame_count(animation_name)
	if walker.always_stepping or not _is_step(animation_name) or count < 4:
		return
	if was_stepping:
		sprite.set_frame_and_progress(kept_frame % count, kept_progress)
	else:
		sprite.frame = walker._next_foot
		walker._next_foot = 4 - walker._next_foot


static func _is_step(animation_name: StringName) -> bool:
	return animation_name.begins_with("walk_") or animation_name.begins_with("run_")


## Its sprite blended as `blend` with what is behind it. `NORMAL` takes away
## the blend put here alone: a material the game gave its sprite stays.
static func blend_with(walker: WgWalker, blend: WgScreenService.Blend) -> void:
	var drawn := walker.get_node_or_null(walker.sprite) as CanvasItem
	if drawn == null:
		return
	if blend == WgScreenService.Blend.NORMAL:
		if drawn.has_meta(OWN_MATERIAL):
			drawn.material = drawn.get_meta(OWN_MATERIAL)[0]
			drawn.remove_meta(OWN_MATERIAL)
		return
	if not drawn.has_meta(OWN_MATERIAL):
		drawn.set_meta(OWN_MATERIAL, [drawn.material])
	var blending := CanvasItemMaterial.new()
	blending.blend_mode = (
		CanvasItemMaterial.BLEND_MODE_ADD
		if blend == WgScreenService.Blend.ADD
		else CanvasItemMaterial.BLEND_MODE_SUB
	)
	drawn.material = blending
