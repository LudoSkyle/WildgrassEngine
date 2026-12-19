## Studio's experience screen in battle (feature 33, step 9), as the
## reference's: a run of experience (the gains of the foes one action, or
## the end of a turn, knocked out) shown at once over the battle blurred.
## "Your Pokémon gained Exp. Points!", then a panel for each of the
## player's Pokémon in the battle's order (`battle/expbar` at `PANELS`):
## its icon's first drawing, its name and the gender's mark 5 after it,
## its level in font 20, "+gain" right-aligned on `GAINED_RIGHT`, its gauge
## (`battle/bars_exp_distrib`, 79 wide). Every gauge fills at once to its
## next level or its gain, as the player's bar does (BTL-068), with the
## `experience_gain` sound; then each level reached in turn: the
## `level_up` sound, `battle/exp_level_up` blinking on its panel, its new
## level, the stats' panel (`battle/exp_stats_bar`) coming up in 0.1 s,
## its moves to learn, then at Confirm going down as fast; then on. Each
## takes the screen.
extends Control

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const _BlurShader := preload("res://addons/wildgrass/studio/look/studio_blur.gdshader")

## The screen.
const SCREEN := Vector2(320, 240)
## Each panel's place, in the battle's order of the player's Pokémon.
const PANELS: Array[Vector2] = [
	Vector2(17, 10),
	Vector2(162, 20),
	Vector2(17, 50),
	Vector2(162, 60),
	Vector2(17, 90),
	Vector2(162, 100)
]
## In a panel: its icon, its name (a box 16 high) and the gender's mark 5
## after it, 6 down; its level and its gain (font 20, 13 high); its gauge,
## 79 wide, a 2-pixel row of background then its fill; its arrow, a sheet
## of three drawings, each a third of a second.
const ICON_AT := Vector2(1, 2)
const NAME_AT := Vector2(37, 3)
const NAME_HEIGHT := 16
const GENDER_GAP := 5
const GENDER_Y := 6.0
const LEVEL_AT := Vector2(37, 18)
const GAINED_RIGHT := Vector2(116, 18)
const SMALL_HEIGHT := 13
const GAUGE_AT := Vector2(37, 29)
const GAUGE_WIDTH := 79
const GAUGE_ROW := 2
const ARROW_AT := Vector2(124, 7)
const ARROW_DRAWINGS := 3
const ARROW_LOOP := 1.0
const TEXT_COLOR := 10
## The stats' panel: up to `STATS_Y` from the screen's bottom in
## `STATS_IN`; the name centred on `STATS_NAME`, the gender's mark at
## `STATS_GENDER`; each stat's name, its value right-aligned on
## `STAT_VALUE` and "+gain" from `STAT_GAIN`, three rows of 19 in two
## columns 156 apart.
const STATS_Y := 144.0
const STATS_IN := 0.1
const STATS_NAME := Vector2(160, 9)
const STATS_GENDER := Vector2(220, 11)
const STAT_AT := Vector2(13, 31)
const STAT_VALUE := 130.0
const STAT_GAIN := 139.0
const STAT_COLUMN := 156.0
const STAT_ROW := 19.0
const STAT_ROWS := 3
const STAT_COLOR := 10
const VALUE_COLOR := 0
const GAIN_COLOR := 16
## The kinds of a run's events after its gains said.
const RUN_KINDS: Array[StringName] = [&"experience", &"level", &"learn"]

## The screen's words: the run's line; each stat's name, in
## `WgPokemon.GROWN_STATS`'s order.
var said := "wg.battle.experience_screen"
var stat_texts: Array[String] = [
	"wg.level_up.hp",
	"wg.level_up.attack",
	"wg.level_up.defense",
	"wg.level_up.special_attack",
	"wg.level_up.special_defense",
	"wg.level_up.speed",
]

var _frame: _Frame
var _panels: Array[Control] = []
var _stats: Control
var _arrows_clock := 0.0


## Builds its blur, its six panels and its stats' panel with `frame`.
func setup(frame: _Frame) -> void:
	_frame = frame
	name = "Experience"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SCREEN
	visible = false
	var blur := ColorRect.new()
	blur.name = "Blur"
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blur.size = SCREEN
	var blurred := ShaderMaterial.new()
	blurred.shader = _BlurShader
	blur.material = blurred
	add_child(blur)
	for at in PANELS.size():
		_panels.append(_build_panel(at))
	_stats = _build_stats()


func _build_panel(at: int) -> Control:
	var panel := Control.new()
	panel.name = "Panel%d" % at
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = PANELS[at]
	add_child(panel)
	_frame.sprite(panel, "battle/expbar", Vector2.ZERO).name = "Background"
	_text(panel, "Name", NAME_AT, TEXT_COLOR, "0", NAME_HEIGHT)
	_frame.sprite(panel, "", Vector2(0, GENDER_Y)).name = "Gender"
	_text(panel, "Level", LEVEL_AT, TEXT_COLOR, "20", SMALL_HEIGHT)
	_text(panel, "Gained", GAINED_RIGHT, TEXT_COLOR, "20", SMALL_HEIGHT)
	var gauge := _frame.sprite(panel, "", GAUGE_AT)
	gauge.name = "Gauge"
	_frame.sprite(gauge, "", Vector2.ZERO).name = "Fill"
	_frame.sprite(panel, "", ARROW_AT).name = "Arrow"
	_frame.sprite(panel, "", ICON_AT).name = "Icon"
	return panel


func _build_stats() -> Control:
	var stats := Control.new()
	stats.name = "Stats"
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.position = Vector2(0, SCREEN.y)
	add_child(stats)
	_frame.sprite(stats, "battle/exp_stats_bar", Vector2.ZERO).name = "Background"
	_frame.label(stats, STATS_NAME, 0, HORIZONTAL_ALIGNMENT_CENTER, VALUE_COLOR).name = "Name"
	_frame.sprite(stats, "", STATS_GENDER).name = "Gender"
	for at in STAT_ROWS * 2:
		var top := STAT_AT + Vector2(STAT_COLUMN * (at / STAT_ROWS), STAT_ROW * (at % STAT_ROWS))
		var row := Control.new()
		row.name = "Row%d" % at
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stats.add_child(row)
		_text(row, "Stat", top, STAT_COLOR)
		_text(row, "Value", Vector2(STAT_VALUE + top.x - STAT_AT.x, top.y), VALUE_COLOR)
		_text(row, "Gain", Vector2(STAT_GAIN + top.x - STAT_AT.x, top.y), GAIN_COLOR)
	return stats


## A text named `text_name` on `parent`, its box at `at`, as the
## reference's `add_text`.
func _text(
	parent: Node, text_name: String, at: Vector2, color: int, font := "0", height := 0
) -> void:
	var made := _frame.label(parent, at, 0, HORIZONTAL_ALIGNMENT_LEFT, color, font, false, height)
	made.name = text_name


# --- Its run ------------------------------------------------------------------


## Where the run of experience from `start` ends: past its gains said, its
## experience, levels and moves learnt.
static func run_end(events: Array[WgBattleEvent], start: int) -> int:
	var at := start
	while at < events.size() and _in_run(events[at]):
		at += 1
	return at


static func _in_run(event: WgBattleEvent) -> bool:
	if event.kind == &"message":
		return event.key.begins_with(WgBattleScreen.GAINED_KEY)
	return event.kind in RUN_KINDS


## Each Pokémon's part of the run from `start` to `end`: its gain in all,
## and its steps as the reference's, each `[experience reached, its level
## event or null, its moves to learn]`: up to its next level, or its gain.
static func plan(events: Array[WgBattleEvent], start: int, end: int) -> Dictionary:
	var parts := {}
	for at in range(start, end):
		var event := events[at]
		if event.kind == &"message":
			continue
		if not parts.has(event.battler):
			parts[event.battler] = {"gained": 0, "steps": []}
		var part: Dictionary = parts[event.battler]
		var steps: Array = part["steps"]
		var last: Array = steps.back() if not steps.is_empty() else []
		if event.kind == &"experience":
			part["gained"] = int(part["gained"]) + event.to - event.from
			if last.is_empty() or last[1] != null:
				steps.append([event.to, null, []])
			else:
				last[0] = event.to
		elif event.kind == &"level":
			last[1] = event
		else:
			(last[2] as Array).append(event)
	return parts


## `battler`'s level and experience as the run from `start` begins: the
## events after it are not shown yet.
static func then_of(battler: WgBattler, events: Array[WgBattleEvent], start: int) -> Array[int]:
	var level := battler.pokemon.level
	var experience := -1
	for at in range(start, events.size()):
		var event := events[at]
		if event.battler != battler:
			continue
		if event.kind == &"level":
			level -= 1
		elif event.kind == &"experience" and experience < 0:
			experience = event.from
	return [level, experience if experience >= 0 else battler.pokemon.experience]


## How far through `level` its gauge is at `experience`, as the
## reference's: full at the next level's threshold; none at the level limit.
static func share_of(pokemon: WgPokemon, level: int, experience: int) -> float:
	if pokemon.maker != null and level >= pokemon.maker.level_limit:
		return 0.0
	var form := pokemon.form_data()
	var curve := form.growth_rate if form != null else WgExperience.Growth.NORMAL
	var low := WgExperience.total(curve, level)
	var high := WgExperience.total(curve, level + 1)
	return clampf(float(experience - low) / maxi(high - low, 1), 0.0, 1.0)


## The gauge's experience `passed` seconds into a step from `from` to `to`
## lasting `seconds`, as the reference counts it: the points passed,
## rounded down.
static func experience_at(from: int, to: int, passed: float, seconds: float) -> int:
	var done := 1.0 if seconds <= 0.0 else passed / seconds
	return clampi(int(from + (to - from + 1) * done), mini(from, to), maxi(from, to))


## The arrow's drawing `seconds` since its panel's level rose.
static func arrow_drawing(seconds: float) -> int:
	return int(fmod(seconds, ARROW_LOOP) / ARROW_LOOP * ARROW_DRAWINGS)


## Where the stats' panel is `passed` seconds into coming up (or going
## down if `going`), in whole pixels.
static func stats_y(passed: float, going: bool) -> float:
	var done := minf(passed / STATS_IN, 1.0)
	return float(int(lerpf(STATS_Y, SCREEN.y, done) if going else lerpf(SCREEN.y, STATS_Y, done)))


## The player's Pokémon in the battle's order once `events` up to `end`
## are played, from `order`: one sent out takes the place in the order of
## the one at its place, as the reference swaps them.
static func order_after(order: Array, events: Array[WgBattleEvent], end: int) -> Array:
	var swapped := order.duplicate()
	for at in mini(end, events.size()):
		var event := events[at]
		var from := swapped.find(event.battler)
		var place := int(event.values.get("position", -1))
		if event.kind != &"send_out" or from < 0 or place < 0 or place >= swapped.size():
			continue
		swapped[from] = swapped[place]
		swapped[place] = event.battler
	return swapped


# --- Played -------------------------------------------------------------------


## Plays the run of experience from `start` on `screen`, its Pokémon in
## `order`: the index after it.
static func play(
	screen: WgStudioBattleScreen, order: Array, events: Array[WgBattleEvent], start: int
) -> int:
	var end := run_end(events, start)
	var layer := screen.experience_screen()
	var parts := plan(events, start, end)
	var shown := order
	var levels := {}
	var experiences := {}
	var gains := {}
	# The HP at each level gained, not as it is once the turn is over.
	var hps := {}
	for battler: WgBattler in shown:
		var then := then_of(battler, events, start)
		levels[battler] = then[0]
		experiences[battler] = then[1]
		gains[battler] = parts[battler]["gained"] if parts.has(battler) else 0
	layer.show_panels(shown, levels, experiences, gains)
	layer.visible = true
	await screen.say(screen._label(layer.said))
	var moving := _moving(shown, parts)
	while not moving.is_empty() and not screen._freed:
		await _fill(screen, shown, moving, parts, levels, experiences)
		for battler: WgBattler in moving:
			var step: Array = (parts[battler]["steps"] as Array).pop_front()
			if step[1] != null:
				await _rise(screen, shown.find(battler), battler, step, levels, experiences)
				hps[battler] = int((step[1] as WgBattleEvent).values.get("hp", battler.hp))
		moving = _moving(shown, parts)
	layer.visible = false
	_refresh_bars(screen, levels, experiences, hps)
	return end


static func _moving(shown: Array, parts: Dictionary) -> Array:
	return shown.filter(
		func(battler: WgBattler) -> bool:
			return parts.has(battler) and not (parts[battler]["steps"] as Array).is_empty()
	)


## Every gauge of `moving` filling at once to its next step, each as long
## as the player's bar would take (BTL-068), with the `experience_gain`
## sound, stopped after.
static func _fill(
	screen: WgStudioBattleScreen,
	shown: Array,
	moving: Array,
	parts: Dictionary,
	levels: Dictionary,
	experiences: Dictionary
) -> void:
	var layer := screen.experience_screen()
	var froms := {}
	var lasting := {}
	var longest := 0.0
	for battler: WgBattler in moving:
		var to: int = parts[battler]["steps"][0][0]
		var from: int = experiences[battler]
		var level: int = levels[battler]
		froms[battler] = from
		var shares := absf(
			share_of(battler.pokemon, level, to) - share_of(battler.pokemon, level, from)
		)
		lasting[battler] = minf(
			WgBattleScreen.EXPERIENCE_FILL * shares, absi(to - from) * WgBattleScreen.FRAME
		)
		longest = maxf(longest, lasting[battler])
	screen._sound(&"experience_gain")
	await screen._animate(
		longest,
		func(t: float) -> void:
			for battler: WgBattler in moving:
				var to: int = parts[battler]["steps"][0][0]
				var value := experience_at(froms[battler], to, t * longest, lasting[battler])
				layer.show_level(shown.find(battler), battler, levels[battler], value, false)
	)
	for battler: WgBattler in moving:
		experiences[battler] = parts[battler]["steps"][0][0]
	if screen.audio != null:
		screen.audio.stop_effects()


## A level reached, as the reference's: the `level_up` sound, the panel's
## arrow and new level, the stats' panel coming up, the moves to learn,
## then at Confirm the panel going down; the arrows gone.
static func _rise(
	screen: WgStudioBattleScreen,
	at: int,
	battler: WgBattler,
	step: Array,
	levels: Dictionary,
	experiences: Dictionary
) -> void:
	var layer := screen.experience_screen()
	var event: WgBattleEvent = step[1]
	levels[battler] = event.to
	screen._sound(&"level_up")
	if at >= 0:
		layer.show_level(at, battler, event.to, experiences[battler], true)
	layer.show_stats(
		battler, event.values.get("before", []), event.values.get("after", []), layer.stat_texts
	)
	await screen._animate(
		STATS_IN, func(t: float) -> void: layer.place_stats(stats_y(t * STATS_IN, false))
	)
	for learnt: WgBattleEvent in step[2]:
		await screen._learn(learnt)
	await screen.wait_confirm()
	await screen._animate(
		STATS_IN, func(t: float) -> void: layer.place_stats(stats_y(t * STATS_IN, true))
	)
	layer.calm()


## The player's bars shown at the levels and experience reached, as the
## reference's after its screen; at the HP of the last level gained, else
## at the HP they showed.
static func _refresh_bars(
	screen: WgStudioBattleScreen, levels: Dictionary, experiences: Dictionary, hps: Dictionary
) -> void:
	for slot in screen._shown.size():
		var battler := screen._shown[slot]
		var bar := screen._bar(slot)
		if battler == null or bar == null or not levels.has(battler):
			continue
		bar.level = levels[battler]
		if hps.has(battler):
			bar.hp = hps[battler]
		elif bar.battler != battler:
			bar.hp = battler.hp
		bar.refresh()
		bar.show_experience(experiences[battler])


# --- Drawn --------------------------------------------------------------------


## Shows a panel for each of `shown` (the player's Pokémon in the battle's
## order), at `levels` and `experiences`, `gains` written; the others
## hidden.
func show_panels(
	shown: Array, levels: Dictionary, experiences: Dictionary, gains: Dictionary
) -> void:
	for at in _panels.size():
		var panel := _panels[at]
		panel.visible = at < shown.size()
		if not panel.visible:
			continue
		var battler: WgBattler = shown[at]
		var pokemon := battler.pokemon
		var written := _frame.texts.label(battler.name())
		_write(panel.get_node(^"Name"), written)
		var gender := panel.get_node(^"Gender") as TextureRect
		gender.texture = _gender(pokemon)
		gender.position.x = NAME_AT.x + _Text.width_of(_frame.look, written) + GENDER_GAP
		var icon := panel.get_node(^"Icon") as TextureRect
		icon.texture = _first_drawing(pokemon.picture(&"icon"))
		var gained := int(gains.get(battler, 0))
		var gain_label := panel.get_node(^"Gained") as Label
		_write(gain_label, "+%d" % gained if gained > 0 else "")
		gain_label.position.x = GAINED_RIGHT.x - _Text.width_of(_frame.look, gain_label.text, "20")
		show_level(at, battler, int(levels[battler]), int(experiences[battler]), false)


## Panel `at` showing `battler` at `level` and `experience`, its arrow if
## `rising`.
func show_level(at: int, battler: WgBattler, level: int, experience: int, rising: bool) -> void:
	var panel := _panels[at]
	var level_word := _frame.texts.label("wg.summary.level")
	_write(panel.get_node(^"Level"), level_word + str(level))
	var bars := _frame.picture("battle/bars_exp_distrib")
	var gauge := panel.get_node(^"Gauge") as TextureRect
	gauge.texture = _cut(bars, Rect2(0, 0, GAUGE_WIDTH, GAUGE_ROW))
	var width := ceili(GAUGE_WIDTH * share_of(battler.pokemon, level, experience))
	(gauge.get_node(^"Fill") as TextureRect).texture = _cut(
		bars, Rect2(0, GAUGE_ROW, width, GAUGE_ROW)
	)
	var arrow := panel.get_node(^"Arrow") as TextureRect
	arrow.visible = rising
	if rising:
		_arrows_clock = 0.0
		_blink()


## The arrows move `seconds` on.
func advance(seconds: float) -> void:
	_arrows_clock += seconds
	_blink()


func _blink() -> void:
	var sheet := _frame.picture("battle/exp_level_up")
	for panel in _panels:
		var arrow := panel.get_node(^"Arrow") as TextureRect
		if arrow.visible:
			arrow.texture = _Frame.cell(sheet, arrow_drawing(_arrows_clock), ARROW_DRAWINGS, 1)


## Hides every arrow.
func calm() -> void:
	for panel in _panels:
		(panel.get_node(^"Arrow") as CanvasItem).visible = false


## The stats' panel for `pokemon` at its level's `before` and `after`
## stats, each stat named by `stat_texts`.
func show_stats(battler: WgBattler, before: Array, after: Array, stat_texts: Array[String]) -> void:
	var written := _frame.texts.label(battler.name())
	_write(_stats.get_node(^"Name"), written)
	(_stats.get_node(^"Gender") as TextureRect).texture = _gender(battler.pokemon)
	for at in STAT_ROWS * 2:
		var row := _stats.get_node(NodePath("Row%d" % at))
		var known := at < after.size() and at < before.size() and at < stat_texts.size()
		(row as CanvasItem).visible = known
		if not known:
			continue
		_write(row.get_node(^"Stat"), _frame.texts.label(stat_texts[at]))
		var value := row.get_node(^"Value") as Label
		_write(value, str(after[at]))
		value.position.x = (
			STAT_VALUE + STAT_COLUMN * (at / STAT_ROWS) - _Text.width_of(_frame.look, value.text)
		)
		_write(row.get_node(^"Gain"), "+%d" % (int(after[at]) - int(before[at])))


## Places the stats' panel at `y`.
func place_stats(y: float) -> void:
	_stats.position.y = y


func panel(at: int) -> Control:
	return _panels[at]


func stats() -> Control:
	return _stats


func _gender(pokemon: WgPokemon) -> Texture2D:
	return _Frame.cell(_frame.picture("battlebar_gender"), int(pokemon.gender), 3, 1)


static func _write(written: Node, text: String) -> void:
	(written as Label).text = text
	_Frame.follow_shadow_of(written)


static func _first_drawing(sheet: Texture2D) -> Texture2D:
	if sheet == null or sheet.get_width() <= sheet.get_height():
		return sheet
	return _cut(sheet, Rect2(0, 0, sheet.get_height(), sheet.get_height()))


static func _cut(sheet: Texture2D, region: Rect2) -> Texture2D:
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = region
	return cut
