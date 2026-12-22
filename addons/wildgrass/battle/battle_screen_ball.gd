## The battle screen's ball thrown at the foe (feature 33, steps 4 and 9):
## the reference's throw and its timings, the ball a `WgBattleBall` moved
## by its middle. Each takes the screen; it holds nothing.
extends RefCounted

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")

## Its flight, from the player's Pokémon's height in the hand, and its arc.
const THROW := 0.4
const ARC := 64.0
## Its middle over the hand, the Pokémon's feet in the air, and over the
## ground once it fell.
const HAND := 40.0
const GROUND := 8.0
## The ball opening, the foe going into it, the ball closing on it.
const OPEN := 0.2
const SHRINK := 0.2
const CLOSE := 0.5
## Its fall, and the bounces heard on the way.
const FALL := 1.0
const BOUNCES: Array[float] = [0.2, 0.6, 1.0]
## Still before the shakes; each shake, at most three, and still after it.
const PAUSE := 0.5
const SHAKE := 0.5
const STILL := 0.5
const SHAKES := 3
## Holding the Pokémon caught; breaking, then the Pokémon growing back.
const CAUGHT := 0.5
const BREAK := 0.5
const GROW := 0.2
## Knocked back where it came from, and the arc it goes in.
const DEFLECT := 0.3
const DEFLECT_ARC := 48.0


## A ball thrown at the foe, as the reference's: from the left in an arc;
## blocked, knocked back; else it opens, the foe goes in, it closes, falls
## and bounces, shakes, then holds it or breaks, the foe back. A critical
## capture is heard as it is thrown, if the game names its sound.
static func throw(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var thrown := screen._node(screen.ball) as WgBattleBall
	var slot := screen._slot_of(event.battler) if event.battler != null else 1
	var sprite := screen._picture(slot)
	var anchor := screen._anchor(slot)
	var start := Vector2(-GROUND, screen._anchor(0).y - HAND)
	var hit := anchor - Vector2(0.0, HAND)
	thrown.hold(_BattleBag.item_of(screen.battle, event.what))
	thrown.centre_on(start)
	thrown.visible = true
	screen._sound(&"send_out")
	if bool(event.values.get("critical", false)):
		screen._sound(&"critical_capture")
	await screen._animate(THROW, _flight.bind(thrown, start, hit, ARC, true))
	if bool(event.values.get("blocked", false)):
		screen._sound(&"ball_deflect")
		await screen._animate(DEFLECT, _flight.bind(thrown, hit, start, DEFLECT_ARC, false))
		thrown.visible = false
		return
	await screen._animate(OPEN, thrown.opening)
	await screen._animate(SHRINK, func(t: float) -> void: sprite.scale = Vector2.ONE * (1.0 - t))
	sprite.visible = false
	screen._sound(&"ball_open")
	await screen._animate(CLOSE, thrown.closing)
	var bounced := [0]
	var fall := func(t: float) -> void:
		var seconds := t * FALL
		while bounced[0] < BOUNCES.size() and seconds >= BOUNCES[bounced[0]] - screen.EPSILON:
			screen._sound(&"ball_bounce")
			bounced[0] += 1
		thrown.centre_on(anchor - Vector2(0.0, GROUND + (HAND - GROUND) * fall_height(t)))
	await screen._animate(FALL, fall)
	await screen._wait(PAUSE)
	for _shake in mini(int(event.to), SHAKES):
		screen._sound(&"ball_shake")
		await screen._animate(SHAKE, thrown.shaking)
		await screen._wait(STILL)
	if bool(event.values.get("caught", false)):
		screen._sound(&"ball_caught")
		await screen._animate(CAUGHT, thrown.catching)
		# Its bar goes; the ball stays until the battle ends.
		screen._bar(slot).shown = false
		return
	screen._sound(&"ball_break")
	await screen._animate(BREAK, thrown.breaking)
	sprite.visible = true
	await screen._animate(GROW, func(t: float) -> void: sprite.scale = Vector2.ONE * t)
	thrown.visible = false


## The ball's height in its fall, 1 where it closed to 0 on the ground,
## `t` from 0 to 1: the reference's, each bounce lower.
static func fall_height(t: float) -> float:
	return absf(cos(2.5 * PI * t) * exp(-2.0 * t))


## The ball `t` of its way from `from` to `to`, `arc` high at its middle;
## `throwing`: its look told.
static func _flight(
	t: float, thrown: WgBattleBall, from: Vector2, to: Vector2, arc: float, throwing: bool
) -> void:
	thrown.centre_on(from.lerp(to, t) - Vector2(0.0, arc * (1.0 - pow(2.0 * t - 1.0, 2.0))))
	if throwing:
		thrown.throwing(t)
