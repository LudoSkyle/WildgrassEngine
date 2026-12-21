## What the ground under a walker does to its steps (feature 36): side
## stairs, slopes, currents and arrows. Static: each function takes the walker first.
extends RefCounted


## The way stairs on `at` go up (its tile data `stairs`); zero: none.
static func stairs_at(walker: WgWalker, at: Vector2i) -> Vector2i:
	var found: Variant = walker.walkers.tiles.data(at, &"stairs")
	return found if found is Vector2i else Vector2i.ZERO


## Where a step `direction` goes across side stairs, as the reference's:
## sideways onto stairs going up that way, diagonally up (zero unless they go
## on above); off stairs going up the other way, diagonally down; else its own.
static func across_stairs(walker: WgWalker, direction: Vector2i) -> Vector2i:
	var cell := walker.cell
	if direction.y == 0 and stairs_at(walker, cell + direction) == direction:
		var up := direction + Vector2i.UP
		return up if stairs_at(walker, cell + up) == direction else Vector2i.ZERO
	if direction.y == 0 and stairs_at(walker, cell) == -direction:
		return direction + Vector2i.DOWN
	return direction


## True if stairs slow a step `way`, as the reference's: up or down, onto
## stairs going up or down; sideways, as it climbs them or comes down them.
static func slowed_on_stairs(walker: WgWalker, way: Vector2i) -> bool:
	var cell := walker.cell
	if way.x == 0:
		return stairs_at(walker, cell + way).y != 0
	var side := Vector2i(signi(way.x), 0)
	return stairs_at(walker, cell + way) == side or stairs_at(walker, cell + way - side) == -side


## True if a walker that slides is pushed down `slope` (not zero): unless
## the `slope_holds` filter hook holds it there (the player on the bike
## pressing the way up, feature 36).
static func slides_down(walker: WgWalker, slope: Vector2i) -> bool:
	return (
		walker.slides
		and slope != Vector2i.ZERO
		and not bool(walker.walkers.hooks.filter(&"slope_holds", false, [walker, slope]))
	)


## The way an arrow on `at` sends a walker (its tile data `arrow`); zero:
## none.
static func arrow_at(walker: WgWalker, at: Vector2i) -> Vector2i:
	var found: Variant = walker.walkers.tiles.data(at, &"arrow")
	return found if found is Vector2i else Vector2i.ZERO


## True if a walker stepping onto `at` starts to slide there: one that
## slides, onto ice, a current, a slope pushing it down or an arrow.
static func slides_onto(walker: WgWalker, at: Vector2i) -> bool:
	return (
		walker.slides
		and (
			walker.walkers.tiles.data(at, &"ice") == true
			or walker.current_at(at) != Vector2i.ZERO
			or slides_down(walker, walker.slope_at(at))
			or arrow_at(walker, at) != Vector2i.ZERO
		)
	)


## True if a sliding walker that ended a step slides on: never from a cell
## whose `slide_stop` is on; from ice, a current, a slope or an arrow; off
## them, while the last arrow it crossed sends it on, as the reference's.
static func slides_on(walker: WgWalker) -> bool:
	var tiles := walker.walkers.tiles
	var at := walker.cell
	if tiles.data(at, &"slide_stop") == true:
		return false
	return (
		tiles.data(at, &"ice") == true
		or walker.current_at(at) != Vector2i.ZERO
		or walker._slope != Vector2i.ZERO
		or arrow_at(walker, at) != Vector2i.ZERO
		or walker._arrow != Vector2i.ZERO
	)


## A slide's next step: on an arrow, its way, kept until the slide stops
## (a current or a slope forgets it); facing that way, or, if the arrow turns
## (`arrow_turns`), a quarter left of its facing at each cell. Else a
## current's way, facing as the `slide_facing` filter hook says (that way by
## default); a slope's way down, facing it; off both, on the way it went.
static func slide(walker: WgWalker) -> bool:
	var push := walker.current_at(walker.cell)
	var arrow := arrow_at(walker, walker.cell)
	if arrow != Vector2i.ZERO:
		walker._arrow = arrow
		walker._arrow_turns = walker.walkers.tiles.data(walker.cell, &"arrow_turns") == true
	elif push != Vector2i.ZERO or walker._slope != Vector2i.ZERO:
		walker._arrow = Vector2i.ZERO
	if walker._arrow != Vector2i.ZERO:
		var turned := Vector2i(walker.facing.y, -walker.facing.x)
		walker._face(turned if walker._arrow_turns else walker._arrow)
		return walker._start_step(walker._arrow, walker._pace, false)
	if push == Vector2i.ZERO and walker._slope != Vector2i.ZERO:
		walker._face(walker._slope)
		return walker._start_step(walker._slope, walker._pace, false)
	if push == Vector2i.ZERO:
		return walker._start_step(walker._heading, walker._pace, false)
	var facing: Variant = walker.walkers.hooks.filter(&"slide_facing", push, [walker])
	walker._face(facing if facing is Vector2i else push)
	return walker._start_step(push, walker._pace, false)
