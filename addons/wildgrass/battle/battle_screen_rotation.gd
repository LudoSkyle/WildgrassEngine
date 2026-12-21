## A rotation battle on the battle screen (feature 46): each side's three
## at the triple's places (`battle_screen_places.gd`), those at the back
## darker by the screen's `rotation_back_tint`, their pictures and bars
## alike; a `rotate` event, the three sliding to their new places along the
## ring. Each takes the screen.
extends RefCounted

const _ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")
const _ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")

## How long the three slide to their new places, in seconds.
const SLIDE := 0.3


## The slots of `side`'s three: its front's, its left's, its right's.
static func slots(side: int) -> Array[int]:
	return [side, side + 2, side + 4]


## As the battle starts, the two at `side`'s back stand at their places,
## darker, their bars with them; none out of a rotation battle, or later.
static func stand_back(screen: WgBattleScreen, side: int) -> void:
	var battle := screen.battle
	if not battle.setup.rotation or battle.turn > 0:
		return
	var three := battle.ring(side)
	for at: int in [1, 2]:
		var slot: int = slots(side)[at]
		if three[at] == null or screen._shown[slot] != null:
			continue
		_place(screen, slot, three[at], three[at].hp, false)
		_tint(screen, slot, 1.0)


## The `rotate` event `event` played: its side's three slide along the ring,
## the one coming (`event.battler`) to the front, the front to the other
## side, in `SLIDE`, each picture and bar with its tint; then each stands at
## its slot, at the HP its bar showed.
static func play(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var side := event.battler.side
	var at := slots(side)
	var before: Array[WgBattler] = []
	var hp: Array[int] = []
	for slot in at:
		var battler := screen._shown[slot]
		before.append(battler)
		hp.append(_ScreenBars.hp_shown(screen, battler) if battler != null else 0)
	# Where each of the three goes: the left one in, it goes left, right,
	# front; the right one in, right, front, left.
	var goes: Array[int] = [2, 0, 1]
	if event.what != &"left":
		goes.assign([1, 2, 0])
	var froms: Array[Vector2] = []
	var bar_froms: Array[Vector2] = []
	for index in 3:
		froms.append(screen._anchor(at[index]))
		bar_froms.append(_bar_place(screen, at[index]))
	await screen._animate(
		SLIDE,
		func(t: float) -> void:
			for index in 3:
				if before[index] == null:
					continue
				var to := goes[index]
				var sprite := screen._picture(at[index])
				if sprite != null:
					sprite.position = froms[index].lerp(froms[to], t)
				var bar := screen._bar(at[index])
				if bar != null:
					bar.position = bar_froms[index].lerp(bar_froms[to], t)
				_tint(screen, at[index], lerpf(_back(index), _back(to), t))
	)
	if screen.is_freed():
		return
	var shown: Array[bool] = []
	for slot in at:
		shown.append(screen._bar(slot) != null and screen._bar(slot).shown)
	for index in 3:
		var sprite := screen._picture(at[index])
		if sprite != null:
			sprite.position = froms[index]
			sprite.visible = false
		var bar := screen._bar(at[index])
		if bar != null:
			bar.position = bar_froms[index]
			bar.shown = false
		screen._shown[at[index]] = null
	for index in 3:
		if before[index] != null:
			var to := goes[index]
			_place(screen, at[to], before[index], hp[index], shown[index])
			_tint(screen, at[to], _back(to))


## How dark the place `index` of the ring is: 0 at the front, 1 at the back.
static func _back(index: int) -> float:
	return 0.0 if index == 0 else 1.0


## `battler` stands at `slot`, at `hp` HP, its bar there (`shown` or not).
static func _place(
	screen: WgBattleScreen, slot: int, battler: WgBattler, hp: int, shown: bool
) -> void:
	screen._shown[slot] = battler
	var sprite := screen._picture(slot)
	if sprite != null:
		screen._set_picture(slot, screen._textures.get(battler))
		sprite.position = screen._anchor(slot)
		sprite.modulate = Color.WHITE
		sprite.visible = true
	var bar := screen._bar(slot)
	if bar != null:
		bar.show_battler(battler, hp, screen._looks.get(battler, {}))
		bar.shown = shown


## The picture and the bar of `slot` darkened by `share` of the screen's
## `rotation_back_tint` (the picture's own tint, a status's, kept apart).
static func _tint(screen: WgBattleScreen, slot: int, share: float) -> void:
	var tint := Color.WHITE.lerp(screen.rotation_back_tint, share)
	var sprite := screen._picture(slot)
	if sprite != null:
		sprite.self_modulate = tint
	var bar := screen._bar(slot)
	if bar != null:
		bar.modulate = tint


## Where the bar of `slot` stands: its place, else where it is.
static func _bar_place(screen: WgBattleScreen, slot: int) -> Vector2:
	var placed: Variant = _ScreenPlaces.bar(screen, slot)
	if placed != null:
		return placed
	var bar := screen._bar(slot)
	return bar.position if bar != null else Vector2.ZERO
