## The party balls of both sides on the battle screen (feature 33, step
## 7c): six a side, one for each Pokémon (`none`, `fainted`, `status`,
## `fine`: `battle_screen_trainer.gd`'s `ball_states()`). The engine's look
## shows them while the player chooses, in a trainer's battle only, as
## small circles; a look draws them its own way.
class_name WgBattlePartyBalls
extends Control

const _ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")

## Where each side's first is, the space between two, the size of one.
const BALLS: Array[Vector2] = [Vector2(190, 132), Vector2(20, 56)]
const BALL_STEP := 12.0
const BALL_RADIUS := 4.0
const BALL_COLORS: Dictionary[StringName, Color] = {
	&"none": Color(0.3, 0.3, 0.3, 0.5),
	&"fainted": Color(0.45, 0.45, 0.45),
	&"status": Color(0.95, 0.6, 0.2),
	&"fine": Color(0.9, 0.2, 0.2),
}

## The battle screen it is on.
var screen: WgBattleScreen
## Each side's states as its circles were drawn last.
var drawn: Array = []

var _circles: Control


## Ready on `on` as its battle begins: hidden, its circles drawn by its
## `Circles` child.
func begin(on: WgBattleScreen) -> void:
	screen = on
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_circles = Control.new()
	_circles.name = "Circles"
	_circles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_circles.draw.connect(_draw_circles)
	add_child(_circles)


## Shown while the player chooses (`on`), in a trainer's battle only, the
## balls as they are then (drawn again as they show).
func choosing(on: bool) -> void:
	visible = on and _BattleTrainer.has_trainer(screen.battle)


func _draw_circles() -> void:
	drawn.clear()
	for side in 2:
		var states := _ScreenTrainer.ball_states(screen.battle, side)
		drawn.append(states)
		for at in states.size():
			var centre := BALLS[side] + Vector2(BALL_STEP * at, 0.0)
			_circles.draw_circle(centre, BALL_RADIUS, BALL_COLORS[states[at]])
