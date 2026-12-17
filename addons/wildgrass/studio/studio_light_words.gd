## Studio's dynamic lights as its scripts call them (`dynamic_light`,
## `<module>::DynamicLight`, feature 40): the engine's lights underneath.
## The Studio layer's; nothing of the engine depends on it.
extends RefCounted

var _lights: WgLightsService


## A light as Studio's scripts hold it (`light_sprite(n)`).
class LightSprite:
	extends RefCounted

	## Whether it shows (`on`).
	var on: bool:
		get:
			return _light.on

	var _light: WgLight

	func _init(light: WgLight) -> void:
		_light = light

	## Steps it once (`update`).
	func update() -> void:
		_light.step()

	## Grows it to `scale` over `ticks` (`scale_to`).
	func scale_to(scale: float, ticks := 0) -> void:
		_light.scale_to(scale, ticks)


func _init(lights: WgLightsService) -> void:
	_lights = lights


## Starts the lights now, or, given `then`, at the end of the next warp,
## then calls `then` with these words to add them (`start { |dl| … }`).
func start(then := Callable()) -> void:
	if then.is_valid():
		_lights.start_after_warp(then.bind(self))
	else:
		_lights.start()


## Clears the lights and lifts the dark (`stop`).
func stop() -> void:
	_lights.stop()


## Holds the lights still, then stops them at the end of the next warp
## (`stop_delay`).
func stop_delay() -> void:
	_lights.stop_after_warp()


## True once started (`started?`).
func started() -> bool:
	return _lights.is_started()


## Adds a light, as `WgLightsService.add`; Studio's growing light's
## `type:` is not written, every light grows from `scale`.
func add(
	character: int, kind: int, animation := 0, zoom_tick := 0, opacity_tick := 0, scale := 1.0
) -> int:
	return _lights.add(character, kind, animation, zoom_tick, opacity_tick, scale)


## Shows light `number` (`switch_on`).
func switch_on(number: int) -> void:
	_lights.switch(number, true)


## Hides light `number` (`switch_off`).
func switch_off(number: int) -> void:
	_lights.switch(number, false)


## Light `number`, or null (`light_sprite`).
func light_sprite(number: int) -> LightSprite:
	var found := _lights.light(number)
	return LightSprite.new(found) if found != null else null


## Light `number` as the game keeps it, or null: the reference's game
## state's entry (`<module>.game_state.<dynamic light>[n]`).
func saved(number: int) -> Variant:
	var kept: Array = _lights.state()["lights"]
	return kept[number] if number >= 0 and number < kept.size() else null
