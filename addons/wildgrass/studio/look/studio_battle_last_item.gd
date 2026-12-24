## The X button on the menu and the last item used on Studio's battle
## screen (feature 33, step 9), as the reference's: the button says the
## last item's name ("None" without one); its panel, over
## `battle/background`, shows `battle/last_item_box` at y 61, the item's
## name at (14, 74), its icon at (240, 63), how many the bag holds at
## (287, 74), its description at (14, 95), 284 wide, and "Use" at
## (151, 149) after the X key at (129, 149), all in colour 0. In a
## triple the button is the reference's Shift: `battle/button_y`'s picture,
## "Shift", hidden while the middle's Pokémon chooses. Each takes the
## screen.
extends RefCounted

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const _Description := preload("res://addons/wildgrass/studio/look/studio_battle_description.gd")
const _BattleShift := preload("res://addons/wildgrass/battle/battle_shift.gd")
const _ScreenSafari := preload("res://addons/wildgrass/battle/battle_screen_safari.gd")

## The X button on the menu, under the Y button.
const BUTTON := Vector2(12, 214)
const BOX_AT := Vector2(0, 61)
const NAME_AT := Vector2(14, 74)
const ICON_AT := Vector2(240, 63)
const COUNT_AT := Vector2(287, 74)
const TEXT_AT := Vector2(14, 95)
const TEXT_WIDTH := 284
const USE_AT := Vector2(151, 149)
const KEY_AT := Vector2(129, 149)
const TEXT_COLOR := 0


## Builds the X button on the menu and the panel over everything.
static func build(screen: WgStudioBattleScreen) -> void:
	var box_at := (screen.get_node(screen.box) as Control).position
	_Description._button(
		screen,
		screen.get_node(screen.menu),
		"battle/button_x",
		BUTTON - box_at,
		_Frame.KEY_CELLS[1],
		screen.no_item_text
	)
	screen._drop(screen.last_item)
	var frame := screen._frame
	var panel := Control.new()
	panel.name = String(screen.last_item).get_file()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Over the bars, as the reference's; under the description.
	screen.add_child(panel)
	screen.move_child(panel, screen.get_node(screen.description).get_index())
	frame.sprite(panel, "battle/background", Vector2.ZERO).name = "Background"
	frame.sprite(panel, "battle/last_item_box", BOX_AT).name = "Box"
	_text(frame, panel, NAME_AT).name = "Name"
	frame.sprite(panel, "", ICON_AT).name = "Icon"
	_text(frame, panel, COUNT_AT).name = "Count"
	var text := frame.label(panel, TEXT_AT, TEXT_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, TEXT_COLOR)
	text.name = "Text"
	var key := frame.sprite(panel, "", KEY_AT)
	key.name = "Key"
	key.texture = _Frame.cell(frame.picture("pokedex/key_short"), _Frame.KEY_CELLS[1], 10, 5)
	var use := _text(frame, panel, USE_AT)
	use.name = "Use"
	_write(use, frame.texts.label(screen.use_text))


## The X button says the last item's name, "None" without one; in a
## triple, "Shift", but for the middle's Pokémon; in a Safari battle, its
## ball's, whose key says how many are left.
static func show_button(screen: WgStudioBattleScreen) -> void:
	var word := screen.get_node(screen.menu).get_node(^"ButtonX/Word")
	if screen.battle.places() == 3:
		var button := word.get_parent() as TextureRect
		button.texture = screen._frame.picture("battle/button_y")
		var own := screen._choosing
		button.visible = own == null or own.position != _BattleShift.MIDDLE
		_write(word, screen._label(screen.shift_text))
		return
	var bag := screen.battle.procedures.bag
	var id := bag.last_battle_item() if bag != null else &""
	if screen.battle.setup.safari:
		id = _ScreenSafari.ball_of(screen.battle)
	var item := bag.item(id) if bag != null and not id.is_empty() else null
	_write(word, screen._label(item.name if item != null else screen.no_item_text))


## `item`'s name, icon, count in the bag and description.
static func show(screen: WgStudioBattleScreen, item: WgItem) -> void:
	var panel := screen.get_node(screen.last_item)
	_write(panel.get_node(^"Name"), screen._label(item.name))
	(panel.get_node(^"Icon") as TextureRect).texture = item.icon
	_write(panel.get_node(^"Count"), str(screen.battle.procedures.bag.count(item.id)))
	_write(
		panel.get_node(^"Text"),
		_Text.wrapped(screen.look, screen._label(item.description), TEXT_WIDTH)
	)


static func _text(frame: _Frame, parent: Node, at: Vector2) -> Label:
	return frame.label(parent, at, 0, HORIZONTAL_ALIGNMENT_LEFT, TEXT_COLOR, "0", false, 16)


static func _write(written: Node, text: String) -> void:
	(written as Label).text = text
	_Frame.follow_shadow_of(written)
