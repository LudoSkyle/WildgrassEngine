## The fourth games' gym leaders' trainer transitions over the map
## (feature 33, step 9), as the reference's. Diamond's: the trainer's bar
## (its `vs_bar`) sliding in from the right in `BAR_IN`, then running
## `BAR_RUN` left each `BAR_LOOP`; from `VS_AT`, the VS beating from twice
## its size to once, `VS_BEATS` times in `VS_BEAT` each; then the
## trainer's mugshot (its `mugshot`), darkened, coming from the right to
## `MUGSHOT_PAST` in `MUGSHOT_IN`, back to `MUGSHOT_AT` in `MUGSHOT_BACK`;
## at `SHADOW_AT`, the map darkened by half, the mugshot lit, a white
## flash in `FLASH`, the trainer's name sliding in from the left, its
## right edge to `MUGSHOT_PAST` in `NAME_IN`; from `WHITE_AT`, the screen
## going white in `WHITE`; black at `SECONDS`. The fourth games' the same,
## but their bar runs each `HGSS_BAR_LOOP`, their VS, about
## `HGSS_VS_MIDDLE`, beats from once its size to half and stays half,
## shaking `SHAKE` about `SHAKE_LOOP` once whole, and their name stands on
## `HGSS_NAME_Y`. The transition's veil draws the flash, the white and the
## black.
extends Control

## The screen.
const SCREEN := Vector2(320, 240)
const BAR_Y := 64.0
const BAR_IN := 0.25
const BAR_LOOP := 0.25
const BAR_RUN := 256.0
## The VS's middle.
const VS_AT := 0.75
const VS_MIDDLE := Vector2(64, 94)
const VS_BEAT := 0.15
const VS_BEATS := 3
const MUGSHOT_PAST := 200.0
const MUGSHOT_AT := 220.0
const MUGSHOT_IN := 0.4
const MUGSHOT_BACK := 0.15
## How dark the mugshot is until `SHADOW_AT`, and the map after.
const DARK := 0.8
const SHADOW := 0.5
const SHADOW_AT := 1.75
## Twenty frames.
const FLASH := 1.0 / 3.0
## Its name's line.
const NAME_Y := 100.0
const NAME_IN := 0.35
const WHITE_AT := 3.5
const WHITE := 0.5
const SECONDS := 4.25
## The fourth games'.
const HGSS_BAR_LOOP := 0.15
const HGSS_VS_MIDDLE := Vector2(64, 99)
const HGSS_NAME_Y := 105.0
const SHAKE := 2.0
const SHAKE_LOOP := 0.05

## The trainer's name, its right edge on its x.
var written: Label
var _shadow: ColorRect
var _bar: TextureRect
var _vs: TextureRect
var _mugshot: TextureRect
var _hgss := false
var _vs_at := Vector2()


## Its `bar`, its `vs` and its `mugshot` (none: not drawn); the fourth
## games' if `hgss`.
func setup(bar: Texture2D, vs: Texture2D, mugshot: Texture2D, hgss: bool) -> void:
	_hgss = hgss
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SCREEN
	_shadow = ColorRect.new()
	_shadow.name = "Shadow"
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow.size = SCREEN
	_shadow.color = Color(0, 0, 0, SHADOW)
	add_child(_shadow)
	_bar = _picture("Bar", bar)
	_vs = _picture("Vs", vs)
	_vs.pivot_offset = _vs.size / 2.0
	_vs_at = (HGSS_VS_MIDDLE if hgss else VS_MIDDLE) - _vs.size / 2.0
	_mugshot = _picture("Mugshot", mugshot)


func _picture(rect_name: String, texture: Texture2D) -> TextureRect:
	var made := TextureRect.new()
	made.name = rect_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.texture = texture
	if texture != null:
		made.size = texture.get_size()
	add_child(made)
	return made


## It `seconds` in, 0 to `SECONDS`.
func show_at(seconds: float) -> void:
	_shadow.visible = seconds >= SHADOW_AT
	_bar.position = Vector2(bar_x(seconds, _hgss), BAR_Y)
	_vs.visible = seconds >= VS_AT
	_vs.scale = Vector2.ONE * vs_scale(seconds, _hgss)
	_vs.position = _vs_at + Vector2.ONE * (shake(seconds) if _hgss else 0.0)
	_mugshot.position = Vector2(mugshot_x(seconds), BAR_Y)
	var lit := 1.0 - DARK if seconds < SHADOW_AT else 1.0
	_mugshot.modulate = Color(lit, lit, lit)
	written.position.x = name_x(seconds) - written.size.x


## Its name's line: the fourth games' if `hgss`.
static func name_y(hgss: bool) -> float:
	return HGSS_NAME_Y if hgss else NAME_Y


## Where its bar is, sideways, `seconds` in: the fourth games' if `hgss`.
static func bar_x(seconds: float, hgss: bool) -> float:
	if seconds < BAR_IN:
		return lerpf(SCREEN.x, 0.0, seconds / BAR_IN)
	var loop := HGSS_BAR_LOOP if hgss else BAR_LOOP
	return -BAR_RUN * fmod(seconds - BAR_IN, loop) / loop


## How big its VS is `seconds` in: the fourth games' if `hgss`, from once
## to half, else from twice to once.
static func vs_scale(seconds: float, hgss: bool) -> float:
	var whole := 0.5 if hgss else 1.0
	var beating := seconds - VS_AT
	if beating < 0.0 or beating >= VS_BEAT * VS_BEATS:
		return whole
	return lerpf(whole * 2.0, whole, fmod(beating, VS_BEAT) / VS_BEAT)


## How far the fourth games' whole VS is shaken, down and right, `seconds`
## in: from `SHAKE` / 2 back, a sine's turn `SHAKE` wide each `SHAKE_LOOP`
## (`BAR_IN` being five of them, as from it in the reference's); still
## while it beats.
static func shake(seconds: float) -> float:
	if seconds < VS_AT + VS_BEAT * VS_BEATS:
		return 0.0
	return -SHAKE / 2.0 + SHAKE * sin(TAU * seconds / SHAKE_LOOP)


## Where its mugshot is, sideways, `seconds` in.
static func mugshot_x(seconds: float) -> float:
	var coming := seconds - VS_AT - VS_BEAT * VS_BEATS
	if coming < MUGSHOT_IN:
		return lerpf(SCREEN.x, MUGSHOT_PAST, maxf(coming / MUGSHOT_IN, 0.0))
	return lerpf(MUGSHOT_PAST, MUGSHOT_AT, minf((coming - MUGSHOT_IN) / MUGSHOT_BACK, 1.0))


## Where its name's right edge is `seconds` in, in whole pixels as the
## reference moves it: off the screen until `SHADOW_AT`.
static func name_x(seconds: float) -> float:
	if seconds < SHADOW_AT:
		return -1.0
	return int(lerpf(0.0, MUGSHOT_PAST, minf((seconds - SHADOW_AT) / NAME_IN, 1.0)))


## Its veil `seconds` in: the flash, the white, then black.
static func veil_at(seconds: float) -> Color:
	if seconds >= SECONDS:
		return Color(0, 0, 0, 1)
	if seconds >= WHITE_AT:
		return Color(1, 1, 1, minf((seconds - WHITE_AT) / WHITE, 1.0))
	if seconds >= SHADOW_AT:
		return Color(1, 1, 1, maxf(1.0 - (seconds - SHADOW_AT) / FLASH, 0.0))
	return Color(1, 1, 1, 0)
