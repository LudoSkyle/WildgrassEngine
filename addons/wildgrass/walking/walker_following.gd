## How a follower steps after its leader (`WgWalkersService.lead()`), as the
## reference's followers. Static.
extends RefCounted


## `follower`'s step after `leader`'s, as the reference's cases: by the way
## `leader` faces, the axis apart first, then along it when two cells or
## more apart, back when on the same line.
static func step_after(leader: WgWalker, follower: WgWalker) -> void:
	var heading := leader.heading
	var direction := Vector2i.ZERO
	if heading.x != 0 and heading.y != 0:
		direction = heading
	else:
		var apart := leader.destination - follower.cell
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
	if direction == Vector2i.ZERO:
		return
	var kept := follower.pace
	if not leader.is_jumping and leader.step_pace > 0.0:
		follower.pace = leader.step_pace
	follower.led_step = true
	follower.step(direction)
	follower.led_step = false
	follower.pace = kept
