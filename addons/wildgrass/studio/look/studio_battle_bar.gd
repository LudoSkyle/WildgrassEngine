## A Pokémon's bar on Studio's battle screen (feature 33, step 9): drawn as
## the reference's info bar, every number read from its code. Its
## background (`battle/battlebar_actor`, `_ally` for a partner's,
## `_enemy` for a foe's), the name in font 20, the gender's mark, the level
## in the font's own figures, the status's mark, the HP gauge of
## `battle/bars_hp` (a row of six by the HP left) under `battle/battlebar_`
## in the game's language; the player's its HP in figures and its
## experience gauge (`battle/bars_exp`, filled across all its 88 pixels);
## a foe's the ball of a species caught, a shiny one's star. A triple's
## (`compact()`) as the reference's `_3v3` bar: 104 wide, its HP gauge 63,
## its experience 58. Shown or
## hidden, it slides in from its edge of the screen or out to it (a foe's
## the top, the player's side's the bottom) in `SLIDE`, a whole pixel at a
## time, as the screen's clock goes (`slide()`).
extends WgBattleBar

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## The HP gauge: 92 wide, a 4-pixel row of background then six rows, one
## for each sixth of the HP left; the player's 33 in, a foe's 23, 13 down;
## the word "HP" 15 to its left.
const HP_WIDTH := 92
const HP_ROW := 4
const HP_STATES := 6
const OWN_HP_AT := Vector2(33, 13)
const FOE_HP_AT := Vector2(23, 13)
const HP_WORD_SHIFT := Vector2(-15, -1)
## The experience gauge: its frame, then 88 wide, a 2-pixel row of
## background then its fill.
const EXPERIENCE_FRAME_AT := Vector2(36, 30)
const EXPERIENCE_AT := Vector2(37, 31)
const EXPERIENCE_WIDTH := 88
const EXPERIENCE_ROW := 2
## The texts' boxes: the name (font 20), the level, the player's HP.
const NAME_AT := Vector2(8, -4)
const LEVEL_AT := Vector2(91, -6)
const HP_TEXT_AT := Vector2(66, 17)
const HP_TEXT_HEIGHT := 10
const TEXT_COLOR := 10
const GENDER_AT := Vector2(81, -3)
const STATUS_AT := Vector2(8, 19)
## A foe's ball, its species caught; the star of a shiny one, a foe's or
## the player's.
const CAUGHT_AT := Vector2(118, 10)
const FOE_STAR_AT := Vector2(119, -4)
const OWN_STAR_AT := Vector2(6, 10)
## The reference's slide, in and out.
const SLIDE := 0.2
## A triple's bar: its pictures `_3v3`; its gauges, its HP in figures, its
## ball caught, gender, level and a foe's star where the reference's go.
const TRIPLE_HP_WIDTH := 63
const TRIPLE_EXPERIENCE_WIDTH := 58
const TRIPLE_HP_TEXT_AT := Vector2(36, 17)
const TRIPLE_CAUGHT_AT := Vector2(89, 10)
const TRIPLE_GENDER_AT := Vector2(71, -3)
const TRIPLE_LEVEL_AT := Vector2(80, -6)
const TRIPLE_FOE_STAR_AT := Vector2(90, 24)

## The Pokédex (`Wildgrass.pokedex`): a foe's species caught shows a ball.
var pokedex: WgPokedexService

var _frame: _Frame
var _background: TextureRect
var _hp_word: TextureRect
var _hp_back: TextureRect
var _hp_fill: TextureRect
var _experience_back: TextureRect
var _experience_fill: TextureRect
var _gender: TextureRect
var _status: TextureRect
var _caught: TextureRect
var _star: TextureRect
## How far in it stands: 1 at its place, 0 out of the screen. As the
## reference's, a bar hidden at once (as the battle begins) stays in: shown,
## it is there; hidden on its way, it is out: shown, it slides in.
var _in := 1.0
## Its place, kept while it slides.
var _home := Vector2.ZERO
## How far its `bounce` has it below its place.
var _lifted := 0
## A triple's bar: the `_3v3` pictures' suffix.
var _suffix := ""


## Builds its pictures and texts with `frame`, the screen's.
func setup(frame: _Frame, dex: WgPokedexService) -> void:
	_frame = frame
	pokedex = dex
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background = frame.sprite(self, "", Vector2.ZERO)
	_background.name = "Background"
	_hp_word = frame.sprite(self, "battle/battlebar_", Vector2.ZERO)
	_hp_word.name = "HpWord"
	_hp_back = frame.sprite(self, "", Vector2.ZERO)
	_hp_back.name = "Gauge"
	_hp_fill = frame.sprite(_hp_back, "", Vector2.ZERO)
	_hp_fill.name = "Fill"
	var experience := Control.new()
	experience.name = "Experience"
	experience.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(experience)
	frame.sprite(experience, "battle/battlebar_exp", EXPERIENCE_FRAME_AT).name = "Frame"
	_experience_back = frame.sprite(experience, "", EXPERIENCE_AT)
	_experience_back.name = "Gauge"
	_experience_fill = frame.sprite(_experience_back, "", Vector2.ZERO)
	_experience_fill.name = "Fill"
	_text(NAME_AT, "20", 16).name = "Name"
	_gender = frame.sprite(self, "", GENDER_AT)
	_gender.name = "Gender"
	_text(LEVEL_AT, "0", 16).name = "Level"
	_text(HP_TEXT_AT, "0", HP_TEXT_HEIGHT).name = "Hp"
	_status = frame.sprite(self, "", STATUS_AT)
	_status.name = "Status"
	_caught = frame.sprite(self, "battle/ball", CAUGHT_AT)
	_caught.name = "Caught"
	_star = frame.sprite(self, "shiny", Vector2.ZERO)
	_star.name = "Star"
	# The engine's nodes it draws its own way.
	gender_label = ^"None"
	level_label = ^"None"
	status_label = ^"None"
	fill = ^"None"
	experience_fill = ^"None"


## A triple's bar, the reference's `_3v3`.
func compact() -> void:
	_suffix = "_3v3"
	gauge = TRIPLE_HP_WIDTH
	_hp_word.texture = _frame.picture("battle/battlebar_3v3_")
	(get_node(^"Experience/Frame") as TextureRect).texture = _frame.picture(
		"battle/battlebar_exp_3v3"
	)
	(get_node(^"Hp") as Control).position = TRIPLE_HP_TEXT_AT
	_caught.position = TRIPLE_CAUGHT_AT
	_gender.position = TRIPLE_GENDER_AT
	(get_node(^"Level") as Control).position = TRIPLE_LEVEL_AT


## The time moves by `seconds`: it goes in or out by them; once out,
## hidden at its place.
func slide(seconds: float) -> void:
	var wanted := 1.0 if shown else 0.0
	if not visible or _in == wanted:
		return
	_in = move_toward(_in, wanted, seconds / SLIDE)
	_place()
	if _in == 0.0:
		visible = false
		position = _home


## Shown, it comes from where it is, at once if in; hidden, it goes as
## time goes, or is out at once if unseen. Its place is read only where it
## rests there: in, or out and unseen; out and seen it stands at its edge
## (shown again before the time moved).
func _shown_changed() -> void:
	if _in == 1.0 or (_in == 0.0 and not visible):
		_home = position - Vector2(0.0, _lifted)
	if shown:
		visible = true
		_place()
	elif not visible:
		_in = 0.0


## At its share `_in` of the way from its edge to its place: as the
## reference's discreet move, the pixel cut down. Shown and in, `bounce`
## below; its slide moves it alone, as the reference's.
func _place() -> void:
	var height := 0.0
	if _background.texture != null:
		height = _background.texture.get_height()
	var edge := get_parent_area_size().y + height
	if battler != null and battler.side == 1:
		edge = -height
	_lifted = bounce if shown and _in == 1.0 else 0
	position = Vector2(_home.x, int(lerpf(edge, _home.y, _in)) + _lifted)


## Its `bounce` changed: shown and in, at its place with it.
func _bounced(_by: int) -> void:
	if shown and _in == 1.0:
		_place()


func refresh() -> void:
	super.refresh()
	var pokemon := battler.pokemon
	var foe := battler.side == 1
	var kind := "enemy" if foe else ("ally" if battler.trainer_index > 0 else "actor")
	_background.texture = _frame.picture("battle/battlebar_" + kind + _suffix)
	var gauge := FOE_HP_AT if foe else OWN_HP_AT
	_hp_back.position = gauge
	_hp_word.position = gauge + HP_WORD_SHIFT
	# None, male, female: the sheet's cells in the gender's order.
	_gender.texture = _Frame.cell(_frame.picture("battlebar_gender"), int(pokemon.gender), 3, 1)
	_status.texture = _Frame.cell(
		_frame.picture("statuts"), WgStudioPartyPlace.STATUS_ROWS.get(battler.status, 0), 1, 10
	)
	_status.visible = WgStudioPartyPlace.STATUS_ROWS.has(battler.status)
	_caught.visible = foe and pokedex.is_caught(pokemon.species, pokemon.form)
	_star.visible = pokemon.is_shiny()
	var foe_star := TRIPLE_FOE_STAR_AT if not _suffix.is_empty() else FOE_STAR_AT
	_star.position = foe_star if foe else OWN_STAR_AT
	var written_level := get_node(^"Level") as Label
	written_level.text = _Frame.figures(level)
	for written: NodePath in [^"Name", ^"Level"]:
		_Frame.follow_shadow_of(get_node(written))


## The gauge's row of the HP left (a sixth each), cut to it, a pixel at
## least while alive; the player's HP in figures.
func show_hp(value: int) -> void:
	super.show_hp(value)
	var most := maxi(battler.max_hp, 1)
	var rate := clampf(float(value) / most, 0.0, 1.0)
	var bars := _frame.picture("battle/bars_hp" + _suffix)
	_hp_back.texture = _cut(bars, Rect2(0, 0, gauge, HP_ROW))
	var width := gauge_width(value, most, gauge)
	_hp_fill.texture = _cut(bars, Rect2(0, HP_ROW * (1 + hp_state(rate)), width, HP_ROW))
	var written := get_node(^"Hp") as Label
	written.text = "%s ▓ %s" % [_Frame.figures(value), _Frame.figures(most)]
	_Frame.follow_shadow_of(written)


## The experience gauge filled across all its 88 pixels as the share
## grows, a pixel at least once begun; a triple's across its 58.
func show_experience(value: int) -> void:
	super.show_experience(value)
	var bars := _frame.picture("battle/bars_exp" + _suffix)
	var most := EXPERIENCE_WIDTH if _suffix.is_empty() else TRIPLE_EXPERIENCE_WIDTH
	_experience_back.texture = _cut(bars, Rect2(0, 0, most, EXPERIENCE_ROW))
	var width := experience_width(experience_share(value), most)
	_experience_fill.texture = _cut(bars, Rect2(0, EXPERIENCE_ROW, width, EXPERIENCE_ROW))


## The experience gauge's width for a share of the level: across all its
## 88 pixels, a pixel at least once begun. Better than the reference: it
## fills the 58 pixels of a triple battle's gauge in its 88.
static func experience_width(share: float, most := EXPERIENCE_WIDTH) -> int:
	return ceili(most * clampf(share, 0.0, 1.0))


## The row of the HP gauge for an HP share: one for each sixth, the full
## gauge in the last.
static func hp_state(rate: float) -> int:
	return mini(int(rate * HP_STATES), HP_STATES - 1)


## A text of the bar in colour 10, font `font`, its box `height` high.
func _text(at: Vector2, font: String, height: int) -> Label:
	return _frame.label(self, at, 0, HORIZONTAL_ALIGNMENT_LEFT, TEXT_COLOR, font, false, height)


## `region` of `sheet`; none for a region of no width, as an atlas of no
## width draws its whole sheet.
static func _cut(sheet: Texture2D, region: Rect2) -> Texture2D:
	if region.size.x <= 0.0:
		return null
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = region
	return cut
