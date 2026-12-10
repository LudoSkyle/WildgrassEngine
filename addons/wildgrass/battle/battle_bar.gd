## A Pokémon's bar on the battle screen (feature 33): its name, gender,
## level, status and HP gauge; the player's shows its HP as numbers. The
## gauge as the reference's: `GAUGE` pixels, its width `ceil(GAUGE × HP
## share)` (1 at least while alive), green from half its HP, yellow from a
## sixth, red under.
class_name WgBattleBar
extends Control

const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

## The gauge's width in pixels.
const GAUGE := 92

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
## Whether the battle shows the bar: the engine's look shows it at once
## (`visible`); another may take its time (`_shown_changed()`).
var shown := false:
	set(value):
		shown = value
		_shown_changed()


## Shows `shown`, its HP as it is now.
func show_battler(shown: WgBattler) -> void:
	battler = shown
	hp = shown.hp
	level = shown.level
	experience = shown.pokemon.experience
	refresh()


## The bar shown or hidden as `shown` says: at once.
func _shown_changed() -> void:
	visible = shown


## Writes its name, gender, level, status and HP shown.
func refresh() -> void:
	if battler == null:
		return
	var pokemon := battler.pokemon
	_set_text(name_label, pokemon.display_name())
	var gender := ""
	if pokemon.gender == WgPokemon.Gender.MALE:
		gender = _label(male_text)
	elif pokemon.gender == WgPokemon.Gender.FEMALE:
		gender = _label(female_text)
	_set_text(gender_label, gender)
	_set_text(level_label, _label(level_text, {"level": level}))
	_set_text(
		status_label,
		(
			""
			if battler.status.is_empty()
			else _label(status_texts.get(battler.status, String(battler.status)))
		)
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
		shown.size.x = gauge_width(value, most)
		shown.color = gauge_colors[gauge_state(share)] if gauge_colors.size() >= 3 else shown.color
	_set_text(hp_label, _label(hp_text, {"hp": value, "max": most}))


## Shows `value` experience at the level shown: the gauge from that level's
## threshold to the next's, full at the level limit.
func show_experience(value: int) -> void:
	experience = value
	var shown := get_node_or_null(experience_fill) as ColorRect
	if battler == null or shown == null:
		return
	shown.size.x = roundi(GAUGE * experience_share(value))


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


## The gauge's width for `value` HP of `most`.
static func gauge_width(value: int, most: int) -> int:
	if value <= 0 or most <= 0:
		return 0
	return maxi(ceili(GAUGE * float(value) / most), 1)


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
