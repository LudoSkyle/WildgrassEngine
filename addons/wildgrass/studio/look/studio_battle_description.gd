## The Y and X buttons and the chosen move's description on Studio's
## battle screen (feature 33, step 9), as the reference's special buttons
## and move description, every number read from its code: built under the
## engine's names, then shown for the move chosen. Each takes the screen.
extends RefCounted

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")

## The Y button on the menu (the player's bars) and the X button on the
## moves (the description): its key at (3, 3), its word at (23, 4) in
## colour 10.
const INFO_BUTTON := Vector2(2, 188)
const DESCRIPTION_BUTTON := Vector2(12, 214)
const BUTTON_KEY_AT := Vector2(3, 3)
const BUTTON_TEXT_AT := Vector2(23, 4)
const WORD_COLOR := 10
## The description over `battle/background`: `battle/description_box` at
## y 61; the move's name at (14, 74); the power's word at (133, 74), its
## value ending at x 210; the accuracy's at (229, 74), ending at x 306; the
## description at (14, 95), 284 wide; the category's word at (117, 149),
## its picture at (175, 150). The words in colour 10, the rest in 0.
const BOX_AT := Vector2(0, 61)
const NAME_AT := Vector2(14, 74)
const POWER_AT := Vector2(133, 74)
const POWER_END := 210.0
const ACCURACY_AT := Vector2(229, 74)
const ACCURACY_END := 306.0
const TEXT_AT := Vector2(14, 95)
const TEXT_WIDTH := 284
const CATEGORY_AT := Vector2(117, 149)
const CATEGORY_PICTURE_AT := Vector2(175, 150)
const TEXT_COLOR := 0
## A value's room, its text ending on its end.
const VALUE_WIDTH := 60


## Builds the Y button on the menu, the X button on the moves and the
## description over everything.
static func build(screen: WgStudioBattleScreen) -> void:
	var box_at := (screen.get_node(screen.box) as Control).position
	_button(
		screen,
		screen.get_node(screen.menu),
		"battle/button_y",
		INFO_BUTTON - box_at,
		_Frame.KEY_CELLS[2],
		screen.button_texts[0]
	)
	_button(
		screen,
		screen.get_node(screen.moves_panel),
		"battle/button_x",
		DESCRIPTION_BUTTON - box_at,
		_Frame.KEY_CELLS[1],
		screen.button_texts[1]
	)
	screen._drop(screen.description)
	var frame := screen._frame
	var panel := Control.new()
	panel.name = String(screen.description).get_file()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Unseen until it fades in.
	panel.modulate.a = 0.0
	# Last: over the bars, as the reference's.
	screen.add_child(panel)
	frame.sprite(panel, "battle/background", Vector2.ZERO).name = "Background"
	frame.sprite(panel, "battle/description_box", BOX_AT).name = "Box"
	_text(frame, panel, NAME_AT, TEXT_COLOR).name = "Name"
	_text(frame, panel, POWER_AT, WORD_COLOR).name = "PowerWord"
	_value(frame, panel, POWER_AT, POWER_END).name = "Power"
	_text(frame, panel, ACCURACY_AT, WORD_COLOR).name = "AccuracyWord"
	_value(frame, panel, ACCURACY_AT, ACCURACY_END).name = "Accuracy"
	# Wrapped as Studio's pictures break it (`show`).
	var text := frame.label(panel, TEXT_AT, TEXT_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, TEXT_COLOR)
	text.name = "Text"
	_text(frame, panel, CATEGORY_AT, WORD_COLOR).name = "CategoryWord"
	frame.sprite(panel, "", CATEGORY_PICTURE_AT).name = "Category"


## `move`'s name, power, accuracy, description and category's picture.
static func show(screen: WgStudioBattleScreen, move: WgMove) -> void:
	var panel := screen.get_node(screen.description)
	var words := screen.description_texts
	var none := screen._label(words[4])
	_write(panel.get_node(^"Name"), screen._label(move.name))
	_write(panel.get_node(^"PowerWord"), screen._label(words[2]))
	_write(panel.get_node(^"Power"), str(move.power) if move.power > 0 else none)
	_write(panel.get_node(^"AccuracyWord"), screen._label(words[3]))
	_write(panel.get_node(^"Accuracy"), str(move.accuracy) if move.accuracy > 0 else none)
	_write(
		panel.get_node(^"Text"),
		_Text.wrapped(screen.look, screen._label(move.description), TEXT_WIDTH)
	)
	_write(panel.get_node(^"CategoryWord"), screen._label(words[1]))
	(panel.get_node(^"Category") as TextureRect).texture = _Frame.cell(
		screen._frame.picture("skill_categories"), move.category, 1, 3
	)


## A button of `picture` at `at` on `parent`: the key of `cell`, `word`.
static func _button(
	screen: WgStudioBattleScreen,
	parent: Node,
	picture: String,
	at: Vector2,
	cell: int,
	word: String
) -> void:
	var frame := screen._frame
	var button := frame.sprite(parent, picture, at)
	button.name = picture.get_file().capitalize().replace(" ", "")
	var key := frame.sprite(button, "", BUTTON_KEY_AT)
	key.name = "Key"
	key.texture = _Frame.cell(frame.picture("pokedex/key_short"), cell, 10, 5)
	var written := _text(frame, button, BUTTON_TEXT_AT, WORD_COLOR)
	written.name = "Word"
	# Built before the screen has its texts: the frame's.
	_write(written, frame.texts.label(word))


static func _text(frame: _Frame, parent: Node, at: Vector2, color: int) -> Label:
	return frame.label(parent, at, 0, HORIZONTAL_ALIGNMENT_LEFT, color, "0", false, 16)


## A value ending at x `end`, on the line of `at`.
static func _value(frame: _Frame, parent: Node, at: Vector2, end: float) -> Label:
	return frame.label(
		parent,
		Vector2(end - VALUE_WIDTH, at.y),
		VALUE_WIDTH,
		HORIZONTAL_ALIGNMENT_RIGHT,
		TEXT_COLOR,
		"0",
		false,
		16
	)


static func _write(written: Node, text: String) -> void:
	(written as Label).text = text
	_Frame.follow_shadow_of(written)
