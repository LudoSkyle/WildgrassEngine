## What a weather draws over a map outside: particles that each live on their
## own, a tiled layer drifting, and the tone of the screen. Everything is
## anchored to the map; the view only says where a particle is born or wraps.
class_name WgWeatherLayer
extends Node2D

const _Daytime := preload("res://addons/wildgrass/daytime/daytime.gd")
const TONE_SHADER := preload("res://addons/wildgrass/weather/weather_tone.gdshader")

## How far the tone's rectangle goes past the view, in pixels.
const MARGIN := 32.0
## Snow's steps aside, drawn at random, and its variety by rank.
const SWAY: Array[int] = [2, 1, 0, -1]
const VARIETY: Array[int] = [2, 1, 1, 0, 0, -1]

## The weather drawn; none: nothing.
var weather: WgWeather
## The day and night its sun fades with; none: never.
var daytime: _Daytime
## The view, in the layer's coordinates.
var view := Rect2(0, 0, 320, 240)
## How strong the weather is, 0 to 9: (power + 1) tenths of its particles
## fall, rounded up, and a layer by power shows as opaque.
var power := 9
## How long the next weather or power shown takes to come or go, in seconds
## (TIM-070): the particles' and the layer's share eases from what shows to
## what the power asks, and a weather going for none falls on, thinning,
## until it is gone. Read by the next `show_weather` only; 0: at once.
var fade_seconds := 0.0
var sprites: Array[Sprite2D] = []
var tiles: Array[Sprite2D] = []
var tone_rect: ColorRect
## The weather's own particle scene, drawn; null without one.
var scene: Node2D

var _places: PackedVector2Array = []
var _lives: PackedFloat64Array = []
var _shown: PackedFloat64Array = []
var _tiles_wide := 0
var _tiles_tall := 0
var _tile_origin := Vector2.ZERO
var _pulse := 0.0
var _pulse_way := 1.0
var _rng := RandomNumberGenerator.new()
var _scene_from: PackedScene
## The share shown while fading, the share it eases to, by how much a
## second; and whether the weather goes once it is reached.
var _fading := false
var _share := 0.0
var _share_to := 0.0
var _share_rate := 0.0
var _leaving := false
## The share drawn by the last weather shown, whatever the power since.
var _drawn := 0.0
## The weather shown once the one leaving is gone.
var _after: WgWeather


func _init() -> void:
	# Over the maps and over a walker always on top, as the reference draws it.
	z_index = WgWalker.ON_TOP_Z + 1
	tone_rect = ColorRect.new()
	tone_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tone_rect.material = ShaderMaterial.new()
	(tone_rect.material as ShaderMaterial).shader = TONE_SHADER
	tone_rect.visible = false
	add_child(tone_rect, false, Node.INTERNAL_MODE_BACK)
	_rng.randomize()


func _process(delta: float) -> void:
	locate()
	advance(delta)


@warning_ignore("shadowed_global_identifier")
func seed(value: int) -> void:
	_rng.seed = value


## Draws `next`, its particles born again; over `fade_seconds`, if set.
func show_weather(next: WgWeather) -> void:
	var seconds := fade_seconds
	fade_seconds = 0.0
	var from := _share if _fading else _drawn
	var to := _power_share() if _falls(next) else 0.0
	# Shown again, at once, as what is already coming: the change goes on
	# (a zone's weather comes before the map is told it changed).
	if seconds <= 0.0 and _fading and next == _coming() and is_equal_approx(to, _share_to):
		return
	_fading = seconds > 0.0 and not is_equal_approx(from, to)
	_leaving = _fading and not _falls(next)
	if _fading:
		_share = from
		_share_to = to
		_share_rate = absf(to - from) / seconds
		if _leaving:
			_after = next
			return
	weather = next
	_drawn = to
	_fit(true)
	var picture: Texture2D = next.layer if next != null else null
	_tiles_wide = ceili(view.size.x / picture.get_width()) + 1 if picture != null else 0
	_tiles_tall = ceili(view.size.y / picture.get_height()) + 1 if picture != null else 0
	while tiles.size() > _tiles_wide * _tiles_tall:
		var gone: Sprite2D = tiles.pop_back()
		gone.queue_free()
	while tiles.size() < _tiles_wide * _tiles_tall:
		var tile := Sprite2D.new()
		tile.centered = false
		add_child(tile)
		tiles.append(tile)
	for tile in tiles:
		tile.texture = picture
		tile.modulate.a = share() if next.layer_by_power else 1.0
	_show_scene(next.particles_scene if next != null else null)
	_pulse = 0.0
	_pulse_way = 1.0


## The share of the weather shown: the power's, a tenth at 0, all at 9;
## while fading, the share reached.
func share() -> float:
	return _share if _fading else _power_share()


## True while a weather or a power comes or goes over time.
func is_fading() -> bool:
	return _fading


## True if `shown` draws something: a weather, not `none`.
static func _falls(shown: WgWeather) -> bool:
	return shown != null and shown.id != &"none"


## The weather a fade under way ends on.
func _coming() -> WgWeather:
	return _after if _leaving else weather


func _power_share() -> float:
	return (clampi(power, 0, 9) + 1) / 10.0


## Where the view is: the camera's, else the viewport's.
func locate() -> void:
	var camera := get_viewport().get_camera_2d() if is_inside_tree() else null
	if camera == null:
		return
	var size := get_viewport_rect().size / camera.zoom
	var corner := to_local(camera.get_screen_center_position() - size / 2.0)
	view = Rect2(corner.round(), size)


## Moves everything on by `delta` seconds.
func advance(delta: float) -> void:
	if _fading:
		_share = move_toward(_share, _share_to, _share_rate * delta)
		_fading = _share != _share_to
		if not _fading and _leaving:
			_leaving = false
			show_weather(_after)
		elif weather != null:
			_fit(false)
	if weather == null:
		tone_rect.visible = false
		return
	for rank in sprites.size():
		_move(rank, delta)
		sprites[rank].position = _places[rank].round()
		sprites[rank].modulate.a = _shown[rank]
	if not tiles.is_empty():
		_drift(delta)
	if scene != null:
		scene.position = view.position
	_tone(delta)


## As many particles as the share shows, each one born again if `again`,
## else those kept going on; the layer's tiles and the weather's scene.
func _fit(again: bool) -> void:
	var next := weather
	var count := (
		ceili(next.particle_count * share())
		if next != null and not next.particles.is_empty()
		else 0
	)
	var kept := 0 if again else mini(count, sprites.size())
	while sprites.size() > count:
		var gone: Sprite2D = sprites.pop_back()
		gone.queue_free()
	while sprites.size() < count:
		var sprite := Sprite2D.new()
		sprite.centered = false
		add_child(sprite)
		sprites.append(sprite)
	_places.resize(count)
	_lives.resize(count)
	_shown.resize(count)
	for rank in range(kept, count):
		sprites[rank].texture = next.picture(rank)
		_lives[rank] = 0.0
		_shown[rank] = 0.0
	if not again:
		for tile in tiles:
			tile.modulate.a = share() if next.layer_by_power else 1.0
		_show_scene(next.particles_scene)
		return


## The weather's own scene drawn, kept if it is the one already drawn, so a
## rain goes on falling from map to map; its GPU emitters given the power's
## share.
func _show_scene(packed: PackedScene) -> void:
	if scene != null and packed != _scene_from:
		scene.queue_free()
		scene = null
	_scene_from = packed
	if packed != null and scene == null:
		var made := packed.instantiate()
		scene = made as Node2D
		if scene == null:
			made.free()
			return
		scene.position = view.position
		add_child(scene)
	if scene == null:
		return
	var nodes: Array[Node] = scene.find_children("*", "", true, false)
	nodes.append(scene)
	for node in nodes:
		if node is GPUParticles2D:
			(node as GPUParticles2D).amount_ratio = share()


## Particle `rank` born again: a splash anywhere in the view, a drop where it
## crosses the view along its slope, for a random distance.
func _born(rank: int) -> void:
	var picture := sprites[rank].texture
	if picture == null:
		return
	var w := float(picture.get_width())
	var h := float(picture.get_height())
	var origin := view.position
	var size := view.size
	if weather.is_splash(rank):
		_places[rank] = Vector2(
			origin.x - w + _rand(size.x + w * 2.0), origin.y - h + _rand(size.y + h * 2.0)
		)
		_lives[rank] = (30 + _rng.randi_range(0, 19)) * 0.01
		_shown[rank] = 0.0
		return
	if weather.fade_seconds > 0.0:
		_places[rank] = Vector2(
			origin.x - w + _rand(size.x + w * 2.0), origin.y - h + _rand(size.y + h * 2.0)
		)
		_lives[rank] = INF
		# Born first at any moment of its fade, so they do not fade as one.
		_shown[rank] = 1.0 if _shown[rank] > 0.0 else _rng.randf_range(0.25, 1.0)
		return
	var velocity := weather.particle_velocity
	var slope := velocity.x / velocity.y if velocity.y != 0.0 else INF
	if absf(slope) >= 1.0:
		var x := origin.x + size.x + _rand(size.x)
		var y := origin.y + size.y - _rand(size.y + h - (size.x / slope))
		_places[rank] = Vector2(x, y)
		_lives[rank] = absf(
			(x - origin.x - size.x / 2.0 + w + _rand(size.x * 8.0 / 5.0)) / velocity.x
		)
	else:
		var x := origin.x - w + _rand(size.x + w - slope * size.y)
		var y := origin.y - h - _rand(size.y)
		_places[rank] = Vector2(x, y)
		_lives[rank] = absf((origin.y - y + size.y / 2.0 + _rand(size.y * 8.0 / 5.0)) / velocity.y)
	_shown[rank] = 1.0


func _move(rank: int, delta: float) -> void:
	var picture := sprites[rank].texture
	if picture == null:
		return
	_lives[rank] -= delta
	if _lives[rank] <= 0.0:
		_born(rank)
		return
	if weather.is_splash(rank):
		_shown[rank] = 1.0 if _lives[rank] < 0.2 else 0.0
		return
	if weather.fade_seconds > 0.0:
		_shown[rank] -= delta / weather.fade_seconds
	var step := weather.particle_velocity * delta
	var place := _places[rank] + step
	var origin := view.position
	var size := view.size
	if weather.floating:
		place.x += step.x * (place.y - origin.y) / (size.y * 3.0)
		place.x += SWAY[_rng.randi_range(0, 3)] * step.x / 8.0
		place.y += VARIETY[rank % 6] * step.y / 10.0
	var w := float(picture.get_width())
	var h := float(picture.get_height())
	if place.x - origin.x > size.x:
		place.x -= size.x
	if place.x - origin.x < -w:
		place.x += size.x
	if place.y - origin.y > size.y:
		place.y -= size.y
	if place.y - origin.y < -h:
		place.y += size.y
	_places[rank] = place
	if _shown[rank] < 0.25 or place.x - origin.x < -w or place.y - origin.y > size.y:
		_born(rank)


## The layer drifts, its tiles put back as they leave the view.
func _drift(delta: float) -> void:
	var tile_size := Vector2(tiles[0].texture.get_size())
	var origin := view.position
	# Held to the view: its origin kept from the view's corner, not the map's.
	var anchor := origin if weather.layer_fixed else Vector2.ZERO
	var start := _tile_origin + weather.layer_velocity * delta + anchor
	while start.x < origin.x - tile_size.x:
		start.x += tile_size.x
	while start.x > origin.x:
		start.x -= tile_size.x
	while start.y < origin.y - tile_size.y:
		start.y += tile_size.y
	while start.y > origin.y:
		start.y -= tile_size.y
	_tile_origin = start - anchor
	for index in tiles.size():
		var place := start.round() + Vector2(index % _tiles_wide, index / _tiles_wide) * tile_size
		if place.x - origin.x < -tile_size.x:
			place.x += _tiles_wide * tile_size.x
		if place.y - origin.y > view.size.y:
			place.y -= _tiles_tall * tile_size.y
		tiles[index].position = place


## The tone: the weather's, beating for the sun and fading at night.
func _tone(delta: float) -> void:
	var tone := weather.tone
	if weather.pulse > 0.0:
		if (_pulse_way > 0.0 and _pulse > weather.pulse) or (_pulse_way < 0.0 and _pulse < 0.0):
			_pulse_way = -_pulse_way
		_pulse += _pulse_way * weather.pulse * delta / weather.pulse_seconds
		tone += weather.pulse_channels * _pulse
	if weather.sunlight and daytime != null:
		tone *= 1.0 - daytime.map_light()
	var material := tone_rect.material as ShaderMaterial
	material.set_shader_parameter(&"tone", tone)
	material.set_shader_parameter(&"gray", weather.gray)
	tone_rect.visible = tone != Vector3.ZERO or weather.gray != 0.0
	tone_rect.position = view.position - Vector2(MARGIN, MARGIN)
	tone_rect.size = view.size + Vector2(MARGIN, MARGIN) * 2.0


## An integer from 0 to `limit`, excluded; 0 for a limit below 1.
func _rand(limit: float) -> float:
	var bound := int(limit)
	return float(_rng.randi_range(0, bound - 1)) if bound > 0 else 0.0
