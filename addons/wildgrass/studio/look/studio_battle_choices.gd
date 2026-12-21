## The choice of a move and of a target on Studio's battle screen (feature
## 33, step 9), as the reference's skill and target choices, every number
## read from its code: built under the engine's names, then shown for the
## Pokémon choosing. Each takes the screen.
extends RefCounted

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const _ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")
const _Formulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _RotationChoice := preload("res://addons/wildgrass/battle/battle_screen_rotation_choice.gd")

## The moves' buttons, as many as the moves from the bottom up: a row of
## `battle/types` (27 high) by the move's type, its name at (28, 6) in
## colour 10; the chosen one 10 to the left, the others at 204 of 255; the
## arrow 20 to the left of a button's place, 6 down.
const MOVE_BUTTONS: Array[Vector2] = [
	Vector2(198, 124), Vector2(198, 153), Vector2(198, 182), Vector2(198, 211)
]
const TYPE_HEIGHT := 27
const MOVE_NAME_AT := Vector2(28, 6)
const MOVE_DIMMED := 204.0 / 255.0
const CHOSEN_SHIFT := Vector2(-10, 0)
const MOVE_ARROW := Vector2(-20, 6)
const TEXT_COLOR := 10
## The chosen move's PP: a row of `battle/pp_box` (none left, half or
## less, more), "PP / max" centred on x 146.
const PP_BOX_AT := Vector2(122, 214)
const PP_ROWS := 3
const PP_TEXT_AT := Vector2(146, 218)
## The targets over `battle/background`: each place's bar, the foes' on
## top, the player's side below; in each, the icon, the name, the gender's
## mark 5 after it and the move's efficiency centred under; the arrow 10 to
## the left of the chosen one and 12 down, going to another in 0.2 s.
const TARGETS: Array[Vector2] = [
	Vector2(29, 65), Vector2(170, 65), Vector2(19, 123), Vector2(160, 123)
]
const TARGET_ARROW := Vector2(-10, 12)
const TARGET_MOVE := 0.2
const ICON_AT := Vector2(1, 1)
const NAME_AT := Vector2(41, 16)
const GENDER_GAP := 5
const EFFICIENCY_AT := Vector2(18, 35)
const EFFICIENCY_WIDTH := 102
## A triple's targets: three a row, `battle/target_bar_*_3v3`, from (3, 32),
## 105 apart across, 104 down; in each, the icon at (6, 0), the name at
## (8, 34), the gender 4 lower, the efficiency at (1, 51); the arrow 2 to
## the right and 12 down.
const TRIPLE_TARGET := Vector2(3, 32)
const TRIPLE_STEP := Vector2(105, 104)
const TRIPLE_ICON_AT := Vector2(6, 0)
const TRIPLE_NAME_AT := Vector2(8, 34)
const TRIPLE_GENDER_DOWN := 4
const TRIPLE_EFFICIENCY_AT := Vector2(1, 51)
const TRIPLE_ARROW := Vector2(2, 12)
## The icon of a Pokémon the move cannot reach, at 128 of 255.
const UNREACHED := 128.0 / 255.0
## A rotation battle's three above the moves (feature 46): the triple's
## target bars, a row from (3, 48), as far apart as a triple's targets,
## between the foes' bars and the moves; the left one, the front, the
## right one, the shown one's icon lit, the others' as a target out of
## reach, no efficiency.
const RING_ROW := Vector2(3, 48)


## Builds the moves' buttons and the PP's box on `box`.
static func build_moves(screen: WgStudioBattleScreen, box: Control) -> void:
	var frame := screen._frame
	var panel := _panel(box, screen.moves_panel)
	for path in screen.move_labels:
		var button := frame.sprite(panel, "", Vector2.ZERO)
		button.name = String(path).get_file()
		_text(frame, button, MOVE_NAME_AT, 0, false).name = "Name"
	var info := frame.sprite(panel, "", PP_BOX_AT - box.position)
	info.name = String(screen.move_info).get_file()
	_text(frame, info, PP_TEXT_AT - PP_BOX_AT, 0, true).name = "Pp"


## Builds the background and the targets' bars on `box`.
static func build_targets(screen: WgStudioBattleScreen, box: Control) -> void:
	var frame := screen._frame
	var panel := _panel(box, screen.targets_panel)
	frame.sprite(panel, "battle/background", -box.position).name = "Background"
	for at in screen.target_labels.size():
		var at_place := TARGETS[mini(at, TARGETS.size() - 1)] - box.position
		_target(frame, panel, at_place, "").name = String(screen.target_labels[at]).get_file()


## Builds a rotation battle's row of three on the moves' panel, hidden.
static func build_ring(screen: WgStudioBattleScreen, box: Control) -> void:
	var row := Control.new()
	row.name = String(screen.rotation_row).get_file()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.visible = false
	screen.get_node(NodePath(String(screen.rotation_row).get_base_dir())).add_child(row)
	for at in screen.rotation_labels.size():
		var at_place := RING_ROW + Vector2(TRIPLE_STEP.x * at, 0) - box.position
		# The player's own bar, its size the picture's: the pointer's place.
		var button := _target(screen._frame, row, at_place, "battle/target_bar_player_3v3")
		button.name = String(screen.rotation_labels[at]).get_file()
		_triple_parts(button)


## The three of `own`'s ring in the row, each on its target bar; the one
## whose moves show lit; a place with none, nothing.
static func show_ring(screen: WgStudioBattleScreen, own: WgBattler) -> void:
	var three := screen.battle.ring(own.side)
	for at in screen.rotation_labels.size():
		var ring_at := _RotationChoice.ROW[at]
		var battler: WgBattler = three[ring_at]
		var button := screen.get_node(screen.rotation_labels[at]) as TextureRect
		button.visible = battler != null
		if battler == null:
			continue
		button.texture = screen._frame.picture("battle/target_bar_" + _kind(battler) + "_3v3")
		_show_one(screen, button, battler, ring_at == screen._ring_at)
		(button.get_node(^"Efficiency") as CanvasItem).visible = false


## The moves of `own`, each on its type's button, and the chosen one's PP;
## the arrow goes to it.
static func show_moves(screen: WgStudioBattleScreen, own: WgBattler) -> void:
	var count := mini(own.moves.size(), MOVE_BUTTONS.size())
	var sheet := screen._frame.picture("battle/types")
	var box_at := (screen.get_node(screen.box) as Control).position
	for at in MOVE_BUTTONS.size():
		var button := screen.get_node(screen.move_labels[at]) as TextureRect
		button.visible = at < count
		if at >= count:
			continue
		var slot := own.moves[at]
		var move := screen._find_move(slot.move)
		# A move the game does not know: the first row, its id.
		var row := int(screen.look.type_rows.get(str(move.type), 0)) if move != null else 0
		button.texture = _cut(sheet, Rect2(0, row * TYPE_HEIGHT, sheet.get_width(), TYPE_HEIGHT))
		_write(
			button.get_node(^"Name"),
			screen._label(move.name) if move != null else String(slot.move)
		)
		button.set_meta(&"place", MOVE_BUTTONS[MOVE_BUTTONS.size() - count + at] - box_at)
	var chosen := own.moves[screen._move_at]
	var info := screen.get_node(screen.move_info) as TextureRect
	var pp_row := 0 if chosen.pp == 0 else (1 if chosen.pp <= chosen.max_pp / 2 else 2)
	info.texture = _Frame.cell(screen._frame.picture("battle/pp_box"), pp_row, 1, PP_ROWS)
	_write(info.get_node(^"Pp"), "%d / %d" % [chosen.pp, chosen.max_pp])
	screen._show_cursor(screen.move_cursor, screen.move_labels, screen._move_at)


## The chosen move's button 10 to the left, lit, the others dimmed.
static func light_moves(screen: WgStudioBattleScreen, at: int) -> void:
	for index in screen.move_labels.size():
		var button := screen.get_node(screen.move_labels[index]) as TextureRect
		if not button.has_meta(&"place"):
			continue
		var place: Vector2 = button.get_meta(&"place")
		button.position = place + (CHOSEN_SHIFT if index == at else Vector2.ZERO)
		button.modulate.a = 1.0 if index == at else MOVE_DIMMED


## Each place's bar: a foe's, a partner's or the player's (a triple's,
## its own); the Pokémon standing there, its icon dimmed if `move` cannot
## reach it, else the move's efficiency on it. A place without a Pokémon:
## nothing; a fainted one's: its bar alone.
static func show_targets(screen: WgStudioBattleScreen, move: WgMove) -> void:
	var frame := screen._frame
	var labels := _ScreenPlaces.grid_labels(screen)
	var triple := _ScreenPlaces.row(screen) == 3
	for path: NodePath in screen.target_labels:
		(screen.get_node(path) as CanvasItem).visible = path in labels
	for at in labels.size():
		var battler := screen.battle.active(
			_ScreenPlaces.grid_side(screen, at), _ScreenPlaces.grid_position(screen, at)
		)
		var button := screen.get_node(labels[at]) as TextureRect
		var suffix := "_3v3" if triple else ""
		button.texture = (
			frame.picture("battle/target_bar_" + _kind(battler) + suffix) if battler else null
		)
		if triple:
			_place_triple(screen, button, at)
		var standing := battler != null and battler.is_alive()
		var reached := battler in screen._targets
		_show_one(screen, button, battler, reached)
		(button.get_node(^"Efficiency") as CanvasItem).visible = standing and reached
		if not standing:
			continue
		_write(
			button.get_node(^"Efficiency"),
			screen._label(screen.efficiency_texts[_efficiency(screen.battle, move, battler)])
		)


## Where the arrow of `cursor` stands by button `at`, in its panel.
static func arrow_place(screen: WgStudioBattleScreen, cursor: NodePath, at: int) -> Vector2:
	var box_at := (screen.get_node(screen.box) as Control).position
	if cursor == screen.menu_cursor:
		return screen.BUTTONS[at] + screen.ARROW_SHIFT - box_at
	if cursor == screen.move_cursor:
		var count := mini(screen._choosing.moves.size(), MOVE_BUTTONS.size())
		return MOVE_BUTTONS[MOVE_BUTTONS.size() - count + at] + MOVE_ARROW - box_at
	if _ScreenPlaces.row(screen) == 3:
		return _triple_at(at) + TRIPLE_ARROW - box_at
	return TARGETS[at] + TARGET_ARROW - box_at


## A triple's target button `at` of the grid, as the reference's.
static func _triple_at(at: int) -> Vector2:
	return TRIPLE_TARGET + TRIPLE_STEP * Vector2(at % 3, at / 3)


## A target's bar at `at` on `parent`, `picture` (none if empty): its
## icon, name, gender and efficiency.
static func _target(frame: _Frame, parent: Node, at: Vector2, picture: String) -> TextureRect:
	var button := frame.sprite(parent, picture, at)
	frame.sprite(button, "", ICON_AT).name = "Icon"
	_text(frame, button, NAME_AT, 0, false).name = "Name"
	frame.sprite(button, "", Vector2(0, NAME_AT.y)).name = "Gender"
	_text(frame, button, EFFICIENCY_AT, EFFICIENCY_WIDTH, true).name = "Efficiency"
	return button


## `battler` on its bar `button`: its icon, dimmed if not `lit`, its name
## and its gender's mark; nothing of it if it is not standing.
static func _show_one(
	screen: WgStudioBattleScreen, button: TextureRect, battler: WgBattler, lit: bool
) -> void:
	var standing := battler != null and battler.is_alive()
	for part: NodePath in [^"Icon", ^"Name", ^"Gender", ^"Efficiency"]:
		(button.get_node(part) as CanvasItem).visible = standing
	if not standing:
		return
	var icon := button.get_node(^"Icon") as TextureRect
	icon.texture = _first_drawing(battler.pokemon.picture(&"icon"))
	icon.modulate.a = 1.0 if lit else UNREACHED
	var written := screen._label(battler.name())
	_write(button.get_node(^"Name"), written)
	var gender := button.get_node(^"Gender") as TextureRect
	gender.texture = _Frame.cell(
		screen._frame.picture("battlebar_gender"), int(battler.pokemon.gender), 3, 1
	)
	var name_at := (button.get_node(^"Name") as Control).position
	gender.position.x = name_at.x + _Text.width_of(screen.look, written) + GENDER_GAP


## A triple's target `button`, the grid's `at`: at its place, its parts
## at the reference's.
static func _place_triple(screen: WgStudioBattleScreen, button: Control, at: int) -> void:
	button.position = _triple_at(at) - (screen.get_node(screen.box) as Control).position
	_triple_parts(button)


## A triple's target `button`'s parts at the reference's.
static func _triple_parts(button: Control) -> void:
	(button.get_node(^"Icon") as Control).position = TRIPLE_ICON_AT
	(button.get_node(^"Name") as Control).position = TRIPLE_NAME_AT
	(button.get_node(^"Gender") as Control).position.y = TRIPLE_NAME_AT.y + TRIPLE_GENDER_DOWN
	var efficiency := button.get_node(^"Efficiency") as Control
	efficiency.position = TRIPLE_EFFICIENCY_AT
	efficiency.set_meta(&"centred_in", Vector2(TRIPLE_EFFICIENCY_AT.x, EFFICIENCY_WIDTH))


## The move's efficiency on `target`, as the reference words it: 0 twice
## or more, 1 none, 2 less than once, 3 else.
static func _efficiency(battle: WgBattle, move: WgMove, target: WgBattler) -> int:
	var factor := _Formulas.type_factor(battle, move.type, target)
	if factor >= 2.0:
		return 0
	if factor == 0.0:
		return 1
	return 2 if factor < 1.0 else 3


static func _kind(battler: WgBattler) -> String:
	if battler.side == 1:
		return "enemy"
	return "ally" if battler.trainer_index > 0 else "player"


static func _panel(box: Control, path: NodePath) -> Control:
	var panel := Control.new()
	panel.name = String(path).get_file()
	box.add_child(panel)
	return panel


static func _text(frame: _Frame, parent: Node, at: Vector2, width: int, centred: bool) -> Label:
	var align := HORIZONTAL_ALIGNMENT_CENTER if centred else HORIZONTAL_ALIGNMENT_LEFT
	return frame.label(parent, at, width, align, TEXT_COLOR, "0", false, 16)


static func _write(written: Node, text: String) -> void:
	(written as Label).text = text
	_Frame.follow_shadow_of(written)


## The first drawing of an icon's sheet, its drawings side by side.
static func _first_drawing(sheet: Texture2D) -> Texture2D:
	if sheet == null or sheet.get_width() <= sheet.get_height():
		return sheet
	return _cut(sheet, Rect2(0, 0, sheet.get_height(), sheet.get_height()))


static func _cut(sheet: Texture2D, region: Rect2) -> Texture2D:
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = region
	return cut
