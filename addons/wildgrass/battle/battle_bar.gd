## A Pokémon's bar on the battle screen (feature 33): its name, gender,
## level, status and HP gauge; the player's shows its HP as numbers. The
## gauge as the reference's: `GAUGE` pixels, its width `ceil(GAUGE × HP
## share)` (1 at least while alive), green from half its HP, yellow from a
## sixth, red under.
class_name WgBattleBar
extends Control

const _StatusWords := preload("res://addons/wildgrass/party/status_words.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

## The gauge's width in pixels.
const GAUGE := 92
## A triple's compact bar (`compact()`): its width, the reference's, and
## its height without the HP in figures.
const COMPACT := Vector2(104, 34)

@export_group("Nodes")
@export var name_label: NodePath = ^"Name"
@export var gender_label: NodePath = ^"Gender"
@export var level_label: NodePath = ^"Level"
@export var status_label: NodePath = ^"Status"
## The `ColorRect` that fills as the HP left; its width is set.
@export var fill: NodePath = ^"Gauge/Fill"
## The HP as numbers (the player's bar); none: not shown.
@export var hp_label: NodePath = ^"Hp"
## The experience gauge (the player's bar, step 3): its frame and the
## `ColorRect` that fills; none: not shown.
@export var experience_gauge: NodePath = ^"Experience"
@export var experience_fill: NodePath = ^"Experience/Fill"

@export_group("Look")
## Red, yellow, green.
@export var gauge_colors: Array[Color] = [
	Color(0.94, 0.25, 0.19), Color(0.97, 0.78, 0.13), Color(0.31, 0.85, 0.44)
]
@export var level_text := "wg.party.level"
## `{hp}`, `{max}`.
@export var hp_text := "wg.party.hp"
@export var male_text := "wg.party.male"
@export var female_text := "wg.party.female"
@export var status_texts: Dictionary[StringName, String] = {
	&"poison": "wg.status.poison",
	&"toxic": "wg.status.toxic",
	&"paralysis": "wg.status.paralysis",
	&"burn": "wg.status.burn",
	&"sleep": "wg.status.sleep",
	&"freeze": "wg.status.freeze",
}

var texts: _Texts
## The battler shown; null: none.
var battler: WgBattler
## The HP shown: the gauge goes down to the battler's.
var hp := 0
## The level and experience shown: they go up to the battler's as its
## experience is played (step 3).
var level := 1
var experience := 0
## The HP and experience gauges' width: `GAUGE`, less on a compact bar.
var gauge := GAUGE
## Whether the battle shows the bar: the engine's look shows it at once
## (`visible`); another may take its time (`_shown_changed()`).
## The values of the last `form` event of its battler (`look_values()` of
## `battler.gd`): the name and the gender it showed as the event was made
## (an illusion's); empty: as it is now.
var look := {}
var shown := false:
	set(value):
		shown = value
		_shown_changed()
## How far below its place it stands, in pixels (above if less than 0):
## the bounce of the Pokémon choosing (`battle_screen_bounce.gd`).
var bounce := 0:
	set(value):
		var by := value - bounce
		bounce = value
		_bounced(by)


## Shows `shown` at `at_hp` HP (none: its HP as it is now). The screen
## plays a turn once the logic is done with it: the HP as it is now may be
## the HP once hit later in the turn. `shown_look`: its last `form`
## event's values (`look`), read for its name and gender.
func show_battler(shown: WgBattler, at_hp := -1, shown_look := {}) -> void:
	battler = shown
	look = shown_look
	hp = at_hp if at_hp >= 0 else shown.hp
	level = shown.level
	experience = shown.pokemon.experience
	refresh()


## A triple's bar, `COMPACT`: as wide as the reference's, its gauges as
## much shorter, its name too, its level and gender as much to the left,
## without the HP in figures, the experience under the HP gauge.
func compact() -> void:
	var less := size.x - COMPACT.x
	if less <= 0.0:
		return
	size = COMPACT
	gauge = GAUGE - int(less)
	for path: NodePath in [gender_label, level_label]:
		var moved := get_node_or_null(path) as Control
		if moved != null:
			moved.position.x -= less
	var named := get_node_or_null(name_label) as Control
	if named != null:
		named.size.x -= less
	var fill_rect := get_node_or_null(fill) as Control
	if fill_rect != null and fill_rect.get_parent() is Control:
		(fill_rect.get_parent() as Control).size.x -= less
	var hp_shown := get_node_or_null(hp_label) as CanvasItem
	if hp_shown != null:
		hp_shown.visible = false
	var frame := get_node_or_null(experience_gauge) as Control
	if frame != null and fill_rect != null:
		frame.size.x -= less
		frame.position.y = (fill_rect.get_parent() as Control).position.y + 8.0


## The bar shown or hidden as `shown` says: at once.
func _shown_changed() -> void:
	visible = shown


## Its `bounce` moved it `by` pixels down: at once.
func _bounced(by: int) -> void:
	position.y += by


## Writes its name, gender, level, status and HP shown.
func refresh() -> void:
	if battler == null:
		return
	_set_text(name_label, _label(str(look.get("name", battler.name()))))
	var shown_gender := battler.gender()
	if look.get("look") is WgPokemon:
		shown_gender = (look["look"] as WgPokemon).gender
	var gender := ""
	if shown_gender == WgPokemon.Gender.MALE:
		gender = _label(male_text)
	elif shown_gender == WgPokemon.Gender.FEMALE:
		gender = _label(female_text)
	_set_text(gender_label, gender)
	_set_text(level_label, _label(level_text, {"level": level}))
	_set_text(
		status_label,
		"" if battler.status.is_empty() else _StatusWords.short(texts, battler.status, status_texts)
	)
	show_hp(hp)
	show_experience(experience)


## Shows `value` HP: the gauge and the numbers.
func show_hp(value: int) -> void:
	hp = value
	if battler == null:
		return
	var most := maxi(battler.max_hp, 1)
	var share := clampf(float(value) / most, 0.0, 1.0)
	var shown := get_node_or_null(fill) as ColorRect
	if shown != null:
		shown.size.x = gauge_width(value, most, gauge)
		shown.color = gauge_colors[gauge_state(share)] if gauge_colors.size() >= 3 else shown.color
	_set_text(hp_label, _label(hp_text, {"hp": value, "max": most}))


## Shows `value` experience at the level shown: the gauge from that level's
## threshold to the next's, full at the level limit.
func show_experience(value: int) -> void:
	experience = value
	var shown := get_node_or_null(experience_fill) as ColorRect
	if battler == null or shown == null:
		return
	shown.size.x = roundi(gauge * experience_share(value))


## The share of the gauge `value` experience fills at the level shown.
func experience_share(value: int) -> float:
	var pokemon := battler.pokemon if battler != null else null
	var form := pokemon.form_data() if pokemon != null else null
	var curve := form.growth_rate if form != null else WgExperience.Growth.NORMAL
	if pokemon != null and pokemon.maker != null and level >= pokemon.maker.level_limit:
		return 1.0
	var low := WgExperience.total(curve, level)
	var high := WgExperience.total(curve, level + 1)
	return clampf(float(value - low) / maxi(high - low, 1), 0.0, 1.0)


## The gauge's width for `value` HP of `most`, `width` wide at most.
static func gauge_width(value: int, most: int, width := GAUGE) -> int:
	if value <= 0 or most <= 0:
		return 0
	return maxi(ceili(width * float(value) / most), 1)


## 0: red (under a sixth), 1: yellow (under half), 2: green.
static func gauge_state(share: float) -> int:
	if share < 1.0 / 6.0:
		return 0
	if share < 0.5:
		return 1
	return 2


func _label(text: String, values := {}) -> String:
	return texts.label(text, values) if texts != null else text


func _set_text(path: NodePath, text: String) -> void:
	var node := get_node_or_null(path) as Label
	if node != null:
		node.text = text
