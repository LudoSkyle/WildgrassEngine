## How a follower steps after its leader (`WgWalkersService.lead()`), as the
## reference's followers. Static.
extends RefCounted


## `follower`'s step after `leader`'s, as the reference's cases: by the way
## `leader` faces, the axis apart first, then along it when two cells or
## more apart, back when on the same line.
static func step_after(leader: WgWalker, follower: WgWalker) -> void:
	var direction := _way_after(leader, follower)
	if direction != Vector2i.ZERO:
		_step(leader, follower, direction)


## `follower`'s step after `leader`'s while its own is under way, as the
## reference's, whose cell goes on at once: it is on the cell it was going
## to, steps from there, and is drawn from where it is, catching up at the
## same pace. False, its step going on, if that must wait for its end: it
## jumps, is held by a sheet animation, or something is in the way.
static func catch_up(leader: WgWalker, follower: WgWalker) -> bool:
	if follower.is_jumping or follower._step_held:
		return false
	var direction := _way_after(leader, follower)
	if direction == Vector2i.ZERO:
		return true
	var tiles := follower.walkers.tiles
	var on := follower.destination
	if (
		(direction.x == 0 or direction.y == 0)
		and not follower.passes_walls
		and not tiles.can_step(on, direction, follower.destination_level, follower)
	):
		return false
	var drawn := follower.global_position
	follower._progress = 1.0
	follower._move(0.0)
	# What the cell it came to set off may have moved it.
	if follower.is_moving or follower.cell != on:
		return true
	_step(leader, follower, direction)
	if not follower.is_moving or follower.is_jumping:
		return true
	var cell := (tiles.center_of(on + Vector2i.ONE) - tiles.center_of(on)).abs()
	var left := (follower._to - drawn).abs() / cell
	follower._from = drawn
	follower._behind = maxf(1.0, maxf(left.x, left.y))
	follower.global_position = drawn
	return true


## The way `follower` steps after `leader`'s step, from the cell it ends on;
## zero: it stays.
static func _way_after(leader: WgWalker, follower: WgWalker) -> Vector2i:
	var heading := leader.heading
	var direction := Vector2i.ZERO
	if heading.x != 0 and heading.y != 0:
		direction = heading
	else:
		var apart := leader.destination - follower.destination
		match leader.facing:
			Vector2i.DOWN:
				direction = (
					Vector2i.LEFT
					if apart.x < 0
					else (
						Vector2i.RIGHT
						if apart.x > 0
						else (
							Vector2i.DOWN
							if apart.y > 1
							else Vector2i.UP if apart.y == 0 else Vector2i.ZERO
						)
					)
				)
			Vector2i.LEFT:
				direction = (
					Vector2i.UP
					if apart.y < 0
					else (
						Vector2i.DOWN
						if apart.y > 0
						else (
							Vector2i.LEFT
							if apart.x < -1
							else Vector2i.RIGHT if apart.x == 0 else Vector2i.ZERO
						)
					)
				)
			Vector2i.RIGHT:
				direction = (
					Vector2i.UP
					if apart.y < 0
					else (
						Vector2i.DOWN
						if apart.y > 0
						else (
							Vector2i.RIGHT
							if apart.x > 1
							else Vector2i.LEFT if apart.x == 0 else Vector2i.ZERO
						)
					)
				)
			Vector2i.UP:
				direction = (
					Vector2i.LEFT
					if apart.x < 0
					else (
						Vector2i.RIGHT
						if apart.x > 0
						else (
							Vector2i.UP
							if apart.y < -1
							else Vector2i.DOWN if apart.y == 0 else Vector2i.ZERO
						)
					)
				)
	return direction


static func _step(leader: WgWalker, follower: WgWalker, direction: Vector2i) -> void:
	var kept := follower.pace
	if not leader.is_jumping and leader.step_pace > 0.0:
		follower.pace = leader.step_pace
	follower.led_step = true
	follower.step(direction)
	follower.led_step = false
	follower.pace = kept
