## The battle screen's ball thrown at the foe (feature 33, step 4): its
## flight, the foe going into it, its fall and bounces, its shakes, then
## the catch or the break, with the reference's timings (the screen's
## `CATCH_*` constants). Each takes the screen; it holds nothing.
extends RefCounted


## A ball thrown at the foe (step 4), as the reference: from the left in an
## arc; blocked, knocked away; else the foe goes into it, it falls and
## bounces, shakes, then holds it (a sparkle) or breaks, the foe back.
static func throw(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var thrown := screen._node(screen.ball) as Control
	var slot := screen._slot_of(event.battler) if event.battler != null else 1
	var sprite := screen._picture(slot)
	var anchor := screen._anchor(slot)
	var ground := anchor - Vector2(thrown.size.x / 2.0, thrown.size.y)
	var hit := ground - Vector2(0.0, WgBattleScreen.CATCH_DROP)
	var start := Vector2(-thrown.size.x, WgBattleScreen.ANCHORS[0].y - 80.0)
	thrown.pivot_offset = thrown.size / 2.0
	thrown.rotation = 0.0
	thrown.modulate = Color.WHITE
	thrown.visible = true
	screen._sound(&"send_out")
	var fly := func(t: float) -> void:
		thrown.position = start.lerp(hit, t) + Vector2(0.0, -WgBattleScreen.CATCH_ARC * sin(PI * t))
	await screen._animate(WgBattleScreen.CATCH_THROW, fly)
	if bool(event.values.get("blocked", false)):
		screen._sound(&"ball_deflect")
		var away := hit + Vector2(-WgBattleScreen.DEFLECT_ARC * 2.0, WgBattleScreen.DEFLECT_ARC)
		var knocked := func(t: float) -> void:
			thrown.position = (
				hit.lerp(away, t) + Vector2(0.0, -WgBattleScreen.DEFLECT_ARC * sin(PI * t))
			)
		await screen._animate(WgBattleScreen.DEFLECT, knocked)
		thrown.visible = false
		return
	screen._sound(&"ball_open")
	var shrink := func(t: float) -> void: sprite.scale = Vector2(1.0 - t, 1.0 - t)
	await screen._animate(WgBattleScreen.CATCH_SHRINK, shrink)
	sprite.visible = false
	var bounces := WgBattleScreen.CATCH_BOUNCES
	var bounced := [0]
	var fall := func(t: float) -> void:
		var seconds := t * bounces[-1]
		while (
			bounced[0] < bounces.size() and seconds >= bounces[bounced[0]] - WgBattleScreen.EPSILON
		):
			screen._sound(&"ball_bounce")
			bounced[0] += 1
		thrown.position = ground - Vector2(0.0, bounce_height(seconds))
	await screen._animate(bounces[-1], fall)
	await screen._wait(WgBattleScreen.CATCH_PAUSE)
	var shake := func(t: float) -> void: thrown.rotation = WgBattleScreen.CATCH_TILT * sin(TAU * t)
	for _shake in int(event.to):
		screen._sound(&"ball_shake")
		await screen._animate(WgBattleScreen.CATCH_SHAKE, shake)
		thrown.rotation = 0.0
		await screen._wait(WgBattleScreen.CATCH_STILL)
	if bool(event.values.get("caught", false)):
		screen._sound(&"ball_caught")
		var sparkle := func(t: float) -> void:
			screen._sparkle = t if t < 1.0 else 0.0
			screen.queue_redraw()
		await screen._animate(WgBattleScreen.CATCH_SPARKLE, sparkle)
		screen._sparkle = 0.0
		screen.queue_redraw()
		# Its bar goes; the ball stays, dimmed, until the battle ends.
		screen._bar(slot).visible = false
		thrown.modulate = Color(0.7, 0.7, 0.7)
		return
	screen._sound(&"ball_break")
	thrown.visible = false
	sprite.visible = true
	var grow := func(t: float) -> void: sprite.scale = Vector2(t, t)
	await screen._animate(WgBattleScreen.CATCH_SHRINK, grow)


## The ball's height above the ground `seconds` into its fall: down from
## where it opened, then each bounce lower.
static func bounce_height(seconds: float) -> float:
	var bounces := WgBattleScreen.CATCH_BOUNCES
	var heights := WgBattleScreen.CATCH_BOUNCE_HEIGHTS
	var drop := WgBattleScreen.CATCH_DROP
	if seconds <= bounces[0]:
		var fall := seconds / bounces[0]
		return drop * (1.0 - fall * fall)
	for at in range(1, bounces.size()):
		if seconds <= bounces[at]:
			var part := (seconds - bounces[at - 1]) / (bounces[at] - bounces[at - 1])
			return heights[mini(at - 1, heights.size() - 1)] * sin(PI * part)
	return 0.0
