## A dynamic light on a character (feature 40), as the reference's: its
## animation's zoom and opacity, a tick at a time, and its scale, which can
## grow. `WgLightsService.light()` gives one; its view draws it.
class_name WgLight
extends RefCounted

## The character it follows: 0 the player, -n the n-th follower, n the
## event of id n on the current map.
var character := 0
## Its kind and animation, by their numbers in the `lights` config.
var kind := 0
var animation := 0
## The ticks it was added at, saved: it starts there again on a load.
var first_zoom_tick := 0
var first_opacity_tick := 0
## Shown; hidden, its ticks still go on.
var on := true
## Its scale now (1: as its picture), the zoom multiplied by it.
var scale := 1.0
## The scale it grows to, saved.
var target_scale := 1.0
## Flash's growth (feature 42), the zoom multiplied by it too; 1 without.
## Not saved: the story's flag gives it back.
var flash := 1.0
## What it shows now.
var zoom := 1.0
var opacity := 255

var _zooms: Array = [1.0]
var _opacities: Array = [255]
var _zoom_tick := 0
var _opacity_tick := 0
var _start_scale := 1.0
var _scale_tick := 0
var _scale_ticks := 0
var _flash_from := 1.0
var _flash_target := 1.0
var _flash_tick := 0
var _flash_ticks := 0


func _init(
	zooms: Array, opacities: Array, zoom_tick := 0, opacity_tick := 0, first_scale := 1.0
) -> void:
	_zooms = zooms
	_opacities = opacities
	first_zoom_tick = zoom_tick
	first_opacity_tick = opacity_tick
	# A tick past the end, or below 0, is read where the list loops to.
	_zoom_tick = zoom_tick % _zooms.size()
	_opacity_tick = opacity_tick % _opacities.size()
	scale = first_scale
	target_scale = first_scale
	zoom = float(_zooms[_zoom_tick]) * scale
	opacity = int(_opacities[_opacity_tick])


## A tick, as the reference's: the animation's ticks go on, shown or not;
## shown, the scale takes its next step and the light the tick's zoom and
## opacity.
func step() -> void:
	_opacity_tick = (_opacity_tick + 1) % _opacities.size()
	_zoom_tick = (_zoom_tick + 1) % _zooms.size()
	if not on:
		return
	if _scale_tick < _scale_ticks:
		# Better than the reference: it ends on its target, as a load puts
		# it, where the reference's stops a step short.
		_scale_tick += 1
		scale = _start_scale + (target_scale - _start_scale) * _scale_tick / _scale_ticks
	if _flash_tick < _flash_ticks:
		_flash_tick += 1
		flash = _flash_from + (_flash_target - _flash_from) * _flash_tick / _flash_ticks
	zoom = float(_zooms[_zoom_tick]) * scale * flash
	opacity = int(_opacities[_opacity_tick])


## Grows (or shrinks) to `target` in `ticks` even steps, taken while it is
## shown; at once below 1.
func scale_to(target: float, ticks := 0) -> void:
	target_scale = target
	_scale_tick = 0
	if ticks < 1:
		scale = target
		_scale_ticks = 0
		return
	_start_scale = scale
	_scale_ticks = ticks


## Flash's growth to `target` in `ticks` even steps, taken while it is
## shown, as `scale_to()`; at once below 1.
func flash_to(target: float, ticks := 0) -> void:
	_flash_target = target
	_flash_tick = 0
	_flash_ticks = maxi(ticks, 0)
	_flash_from = flash
	if _flash_ticks == 0:
		flash = target
