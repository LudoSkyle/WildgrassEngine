## The banner of an ability or a held item on Studio's battle screen
## (feature 33, step 9), drawn as the reference's: its background
## (`battle/ability_bar_actor`, `_ally` for a partner's, `_enemy` for a
## foe's), the ability's or the item's name alone in colour 10, and its
## Pokémon's icon, its first drawing; it slides a whole pixel at a time.
extends WgBattleBanner

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _LevelUp := preload("res://addons/wildgrass/party/level_up_screen.gd")

## The background's size.
const SIZE := Vector2(141, 36)
## The name, 16 high, and the icon: the player's side's, then a foe's.
const TEXT_AT: Array[Vector2] = [Vector2(14, 10), Vector2(41, 10)]
const ICON_AT: Array[Vector2] = [Vector2(107, 1), Vector2(2, 1)]
const TEXT_HEIGHT := 16
const TEXT_COLOR := 10

var _frame: _Frame
var _background: TextureRect
var _text: Label
var _icon: TextureRect


## Builds its pictures and its text with `frame`, the screen's, for a
## place of the player's side or, if `foe`, a foe's.
func setup(frame: _Frame, foe: bool) -> void:
	_frame = frame
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	size = SIZE
	_background = frame.sprite(self, "", Vector2.ZERO)
	_background.name = "Background"
	var side := 1 if foe else 0
	_text = frame.label(
		self, TEXT_AT[side], 0, HORIZONTAL_ALIGNMENT_LEFT, TEXT_COLOR, "0", false, TEXT_HEIGHT
	)
	_text.name = "Text"
	_icon = frame.sprite(self, "", ICON_AT[side])
	_icon.name = "Icon"


func write(battler: WgBattler, what: String) -> void:
	var kind := "enemy" if battler.side == 1 else ("ally" if battler.trainer_index > 0 else "actor")
	_background.texture = _frame.picture("battle/ability_bar_" + kind)
	_text.text = what
	_icon.texture = _LevelUp.first_drawing(battler.pokemon.picture(&"icon"))


## As the reference's discreet move: the pixel cut down.
func slide_to(x: float) -> void:
	position.x = int(x)
