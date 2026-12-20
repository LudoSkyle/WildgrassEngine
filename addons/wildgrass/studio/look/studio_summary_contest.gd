## The contest and ribbons pages of Studio's summary (feature 27, step 5;
## feature 26, step 2), drawn as the reference draws them. Each function
## takes the screen; it holds nothing.
##
## Contest: `summary/contest`'s first half, the five conditions' labels
## around a shape that reaches each one's value, the sheen's stars, the four
## moves with their condition; while moves are picked, its second half, the
## move's condition, appeal and jamming hearts and what it does in contests.
## Ribbons: `summary/ribbons`, twelve ribbons a view (four a row), the one
## picked and the title's framed, its name, description and title below.
extends RefCounted

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const _SummaryPointer := preload("res://addons/wildgrass/party/summary_pointer.gd")

## The page's picture: two halves of 214, the conditions then the move.
const PAGE_HEIGHT := 214
## Where each condition's label stands, cool to tough (its row of the
## conditions' sheet, 1 to 5).
const CONDITION_LABELS: Array[Vector2] = [
	Vector2(194, 21), Vector2(243, 44), Vector2(232, 99), Vector2(157, 99), Vector2(146, 44)
]
## The shape's corners at nothing and at the most, cool to tough.
const SHAPE_LEAST: Array[Vector2] = [
	Vector2(210.5, 67.5),
	Vector2(213.5, 69.5),
	Vector2(212.5, 72.5),
	Vector2(208.5, 72.5),
	Vector2(207.5, 69.5)
]
const SHAPE_MOST: Array[Vector2] = [
	Vector2(210.5, 39.5),
	Vector2(240.5, 61.5),
	Vector2(229.5, 95.5),
	Vector2(192.5, 95.5),
	Vector2(180.5, 61.5)
]
const SHAPE_FILL := Color8(127, 233, 210, 150)
const SHAPE_OUTLINE := Color8(65, 142, 192)
## The sheen: a star every 16, so many at most, from (162, 120), 9 apart.
const STARS := 16
const STAR_SHEEN := 16
const STARS_AT := Vector2(162, 120)
const STAR_STEP := 9
## The move's hearts: so many at most, right to left from x 300, 10 apart;
## appeal at y 40 (the hearts' second row), jamming at y 57 (the third).
const HEARTS := 8
const HEARTS_RIGHT := 300
const HEART_STEP := 10
const APPEAL_Y := 40
const JAM_Y := 57
## A condition's cell in the conditions' sheet.
const CONDITION_CELL := Vector2(32, 14)
## The ribbons: the first's corner, the step between two, four a row.
const RIBBONS_AT := Vector2(120, 17)
const RIBBON_STEP := Vector2(45, 39)


## The shape of the conditions, as the reference's: filled, its outline a
## pixel wide outside it.
class ConditionShape:
	extends Control

	var corners := PackedVector2Array()

	func _draw() -> void:
		if corners.size() < 3:
			return
		draw_colored_polygon(corners, SHAPE_FILL)
		var outside := outline_of(corners, 1.0)
		for at in corners.size():
			var next := (at + 1) % corners.size()
			draw_colored_polygon(
				PackedVector2Array([corners[at], corners[next], outside[next], outside[at]]),
				SHAPE_OUTLINE
			)

	## Each corner of a convex shape moved `thickness` outward, its edges
	## kept parallel, as the reference's outline is built.
	static func outline_of(points: PackedVector2Array, thickness: float) -> PackedVector2Array:
		var middle := Vector2.ZERO
		for point in points:
			middle += point
		middle /= points.size()
		var moved := PackedVector2Array()
		for at in points.size():
			var before := points[(at - 1 + points.size()) % points.size()]
			var point := points[at]
			var after := points[(at + 1) % points.size()]
			var first := _outward(before, point, middle)
			var second := _outward(point, after, middle)
			moved.append(point + (first + second) / (1.0 + first.dot(second)) * thickness)
		return moved

	static func _outward(from: Vector2, to: Vector2, middle: Vector2) -> Vector2:
		var normal := Vector2(from.y - to.y, to.x - from.x).normalized()
		return -normal if normal.dot(middle - from) > 0.0 else normal


## The conditions' sheet as the reference finds it: `conditions_<language>`,
## else `conditions`; read once for the look.
static func conditions_sheet(look_config: WgStudioLookConfig, language: String) -> Texture2D:
	var found := _Look.picture(look_config, look_config.interface_folder, "conditions_" + language)
	return (
		found
		if found != null
		else _Look.picture(look_config, look_config.interface_folder, "conditions")
	)


## Condition `condition`'s cell of the conditions' sheet (cool 1 to tough
## 5); null for none.
static func condition_cell(screen: WgStudioSummaryScreen, condition: StringName) -> Texture2D:
	var row := WgSummaryScreen.CONDITIONS.find(condition) + 1
	var sheet := conditions_sheet(screen.look, screen._frame.language)
	if row <= 0 or sheet == null:
		return null
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = Rect2(Vector2(0, row * CONDITION_CELL.y), CONDITION_CELL)
	return cut


## The shape's corners for `conditions` (cool to tough), each between its
## corners at nothing and at the most as far as its value goes to `most`.
static func shape_corners(conditions: Dictionary, most: int) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for at in WgSummaryScreen.CONDITIONS.size():
		var value := clampi(int(conditions.get(WgSummaryScreen.CONDITIONS[at], 0)), 0, most)
		var rate := float(value) / most if most > 0 else 0.0
		corners.append(SHAPE_LEAST[at] + (SHAPE_MOST[at] - SHAPE_LEAST[at]) * rate)
	return corners


static func build_contest(screen: WgStudioSummaryScreen, page: Control) -> void:
	var frame := screen._frame
	var conditions := Control.new()
	conditions.name = "Conditions"
	conditions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(conditions)
	for at in CONDITION_LABELS.size():
		var label := frame.sprite(conditions, "", CONDITION_LABELS[at])
		label.name = "Condition%d" % at
		label.texture = condition_cell(screen, WgSummaryScreen.CONDITIONS[at])
		if label.texture != null:
			label.size = CONDITION_CELL
	screen._box_text(conditions, "Sheen", 154, 116, 0, 10)
	for at in STARS:
		frame.sprite(conditions, "contest/star", STARS_AT + Vector2(STAR_STEP * at, 0)).name = (
			"Star%d" % at
		)
	var shape := ConditionShape.new()
	shape.name = "Shape"
	shape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shape.size = Vector2(320, PAGE_HEIGHT)
	conditions.add_child(shape)
	var info := Control.new()
	info.name = "Info"
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(info)
	screen._grid(info, "ConditionWord", 0, 0, 0, "condition")
	screen._grid(info, "AppealWord", 1, 0, 0, "appeal")
	screen._grid(info, "JamWord", 2, 0, 0, "jam")
	for kind: Array in [["Appeal", APPEAL_Y, 1], ["Jam", JAM_Y, 2]]:
		var heart := _Frame.cell(frame.picture("contest/hearts"), kind[2], 1, 3)
		for at in HEARTS:
			var made := frame.sprite(info, "", Vector2(HEARTS_RIGHT - HEART_STEP * at, kind[1]))
			made.name = "%s%d" % [kind[0], at]
			made.texture = heart
			if heart != null:
				made.size = heart.get_size()
	screen._box_text(
		info,
		"Description",
		WgSummaryScreen.COLUMNS[0],
		WgSummaryScreen.FIRST_LINE + 3 * WgSummaryScreen.LINE,
		195,
		1,
		"0",
		16,
		true
	)
	frame.sprite(info, "", Vector2(275, 21)).name = "Condition"
	for at in WgStudioSummaryScreen.MOVE_CORNERS.size():
		var slot := Control.new()
		slot.name = "Move%d" % at
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.position = WgStudioSummaryScreen.MOVE_CORNERS[at]
		page.add_child(slot)
		var selector := frame.sprite(slot, "summary/move_selector", Vector2(-8, 0))
		selector.name = "Selector"
		slot.size = selector.size
		_SummaryPointer.listen_move(screen, slot, at)
		frame.sprite(slot, "", Vector2(0, 2)).name = "Condition"
		screen._box_text(slot, "Name", 34, 0, 110, 0)
		screen._box_text(slot, "PpWord", 34, 16, 110, 0).text = screen._word("pp")
		_Look.follow_shadow(slot.get_node(^"PpWord"))
		screen._box_text(slot, "Pp", 34, 16, 100, 1, "0", 16, false, HORIZONTAL_ALIGNMENT_CENTER)


static func fill_contest(screen: WgStudioSummaryScreen) -> void:
	var pokemon := screen.pokemon
	var picking := screen.picking
	var sheet := screen._frame.picture("summary/contest")
	var background := screen.part("Contest/Picture") as TextureRect
	if sheet != null:
		var half := AtlasTexture.new()
		half.atlas = sheet
		half.region = Rect2(0, PAGE_HEIGHT if picking else 0, sheet.get_width(), PAGE_HEIGHT)
		background.texture = half
		background.size = half.region.size
	(screen.part("Contest/Conditions") as CanvasItem).visible = not picking
	(screen.part("Contest/Info") as CanvasItem).visible = picking
	var count := pokemon.moves.size()
	var cursor := clampi(screen.move_cursor, 0, maxi(count - 1, 0))
	for at in WgStudioSummaryScreen.MOVE_CORNERS.size():
		var slot := screen.part("Contest/Move%d" % at) as Control
		slot.visible = at < count
		if at >= count:
			continue
		var move: WgMove = screen._move(pokemon.moves[at].move)
		var selector := slot.get_node(^"Selector") as TextureRect
		selector.visible = at == cursor or at == screen.move_held
		selector.texture = (
			WgStudioSummaryScreen.held_selector(screen.look, screen._frame.language)
			if at == screen.move_held
			else screen._frame.picture("summary/move_selector")
		)
		(slot.get_node(^"Condition") as TextureRect).texture = (
			condition_cell(screen, move.contest_condition) if move != null else null
		)
		screen._write(
			"Contest/Move%d/Name" % at,
			screen._label(move.name) if move != null else String(pokemon.moves[at].move)
		)
		screen._write(
			"Contest/Move%d/Pp" % at, "%d / %d" % [pokemon.moves[at].pp, pokemon.moves[at].max_pp]
		)
	if not picking:
		# Right-aligned in a box of no width: it ends at x 154.
		screen._write("Contest/Conditions/Sheen", screen._word("sheen"), true)
		var stars := ceili(pokemon.conditions.get(&"sheen", 0) / float(STAR_SHEEN))
		for at in STARS:
			(screen.part("Contest/Conditions/Star%d" % at) as CanvasItem).visible = at < stars
		var shape := screen.part("Contest/Conditions/Shape") as ConditionShape
		shape.corners = shape_corners(pokemon.conditions, screen._config().max_condition)
		shape.queue_redraw()
		return
	var shown: WgMove = screen._move(pokemon.moves[cursor].move) if count > 0 else null
	(screen.part("Contest/Info") as CanvasItem).visible = shown != null
	if shown == null:
		return
	for kind: Array in [["Appeal", shown.appeal], ["Jam", shown.jam]]:
		for at in HEARTS:
			(screen.part("Contest/Info/%s%d" % [kind[0], at]) as CanvasItem).visible = at < kind[1]
	screen._write(
		"Contest/Info/Description",
		_Text.wrapped(screen.look, screen._label(shown.contest_description), 195)
	)
	var condition := screen.part("Contest/Info/Condition") as TextureRect
	condition.texture = condition_cell(screen, shown.contest_condition)
	condition.visible = condition.texture != null
	if condition.texture != null:
		condition.size = CONDITION_CELL


static func build_ribbons(screen: WgStudioSummaryScreen, page: Control) -> void:
	var frame := screen._frame
	for at in WgSummaryScreen.RIBBON_COLUMNS * WgSummaryScreen.RIBBON_ROWS:
		var place := Control.new()
		place.name = "Ribbon%d" % at
		place.mouse_filter = Control.MOUSE_FILTER_IGNORE
		place.position = (
			RIBBONS_AT
			+ Vector2(
				RIBBON_STEP.x * (at % WgSummaryScreen.RIBBON_COLUMNS),
				RIBBON_STEP.y * floori(at / float(WgSummaryScreen.RIBBON_COLUMNS))
			)
		)
		page.add_child(place)
		frame.sprite(place, "", Vector2.ZERO).name = "Picture"
		frame.sprite(place, "summary/ribbon_selector", Vector2.ZERO).name = "Selector"
		frame.sprite(place, "summary/title_ribbon_selector", Vector2.ZERO).name = "Title"
	screen._box_text(page, "Name", 13, 138, 100, 0)
	screen._box_text(page, "Description", 13, 154, 294, 0, "0", 16, true)
	screen._box_text(page, "Title", 13, 186, 294, 0)
	var none := screen._box_text(
		page, "None", 110, 60, 200, 0, "0", 16, false, HORIZONTAL_ALIGNMENT_CENTER
	)
	none.text = screen._word("no_ribbons")


static func fill_ribbons(screen: WgStudioSummaryScreen) -> void:
	var pokemon := screen.pokemon
	for at in WgSummaryScreen.RIBBON_COLUMNS * WgSummaryScreen.RIBBON_ROWS:
		var place := screen.part("Ribbons/Ribbon%d" % at) as Control
		var index := screen.ribbon_offset + at
		var id: StringName = pokemon.ribbons[index] if index < pokemon.ribbons.size() else &""
		place.visible = not id.is_empty()
		if id.is_empty():
			continue
		var ribbon := screen.ribbon_of(id)
		var shown := place.get_node(^"Picture") as TextureRect
		shown.texture = ribbon.picture if ribbon != null else null
		if shown.texture != null:
			shown.size = shown.texture.get_size()
		(place.get_node(^"Selector") as CanvasItem).visible = index == screen.ribbon_cursor
		(place.get_node(^"Title") as CanvasItem).visible = pokemon.title_ribbon == id
	(screen.part("Ribbons/None") as CanvasItem).visible = pokemon.ribbons.is_empty()
	if pokemon.ribbons.is_empty():
		screen._write("Ribbons/None", screen._word("no_ribbons"))
	var picked := screen.picked_ribbon()
	screen._write("Ribbons/Name", screen._label(picked.name) if picked != null else "")
	screen._write(
		"Ribbons/Description",
		_Text.wrapped(screen.look, screen._label(picked.description), 294) if picked != null else ""
	)
	screen._write("Ribbons/Title", screen.title_line(picked) if picked != null else "")
