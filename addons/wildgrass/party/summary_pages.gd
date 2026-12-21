## The summary's pages as the engine's scene draws them (feature 26): Memo,
## Stats, Moves, Contest and Ribbons written on the reference's grid, two
## columns, a line every 16 pixels. The labels and bars are the screen's,
## kept and reused in order by every page; the ones a page does not use are
## hidden. The reference builds its pages once and only fills them. A look
## that replaces `_show_page()` draws its own and never comes here. Holds
## nothing.
extends RefCounted


## Writes the page shown in `holder`, then hides what it did not use.
static func show(screen: WgSummaryScreen, holder: Node) -> void:
	screen._labels_used = 0
	screen._bars_used = 0
	match screen.page_shown:
		&"memo":
			_memo(screen, holder)
		&"stats":
			_stats(screen, holder)
		&"moves":
			_moves(screen, holder)
		&"contest":
			_contest(screen, holder)
		&"ribbons":
			_ribbons(screen, holder)
	for at in range(screen._labels_used, screen._labels.size()):
		screen._labels[at].visible = false
	for at in range(screen._bars_used, screen._bars.size()):
		screen._bars[at].visible = false


static func _memo(screen: WgSummaryScreen, holder: Node) -> void:
	var pokemon := screen.pokemon
	_line(screen, holder, 0, 0, screen._word("name"))
	_line(screen, holder, 0, 1, "", screen._label(screen._species_name()))
	if pokemon.is_egg():
		_text(screen, holder, Vector2(13, 138), 294, screen._egg_text())
		return
	_line(screen, holder, 1, 0, screen._word("dex_number"), "%03d" % screen.dex_number())
	_line(screen, holder, 1, 1, screen._word("level"), str(pokemon.level))
	_line(screen, holder, 2, 0, screen._word("type"))
	_line(
		screen,
		holder,
		2,
		1,
		"",
		" / ".join(
			_type_names(screen, pokemon.form_data().types if pokemon.form_data() != null else [])
		)
	)
	_line(screen, holder, 3, 0, screen._word("trainer"), pokemon.trainer_name)
	_line(screen, holder, 3, 1, screen._word("trainer_id"), "%05d" % (pokemon.trainer_id % 100000))
	_line(screen, holder, 4, 0, screen._word("experience"))
	_line(screen, holder, 4, 1, "", str(pokemon.experience))
	_line(screen, holder, 5, 0, screen._word("to_next"))
	_line(screen, holder, 5, 1, "", str(screen.to_next_level()))
	_bar(
		screen,
		holder,
		Vector2(
			WgSummaryScreen.COLUMNS[1], WgSummaryScreen.FIRST_LINE + 6 * WgSummaryScreen.LINE - 2
		),
		WgSummaryScreen.COLUMN_WIDTH,
		screen.level_progress(),
		Color(0.35, 0.6, 0.95)
	)
	var item := screen._item(pokemon.held_item) if not pokemon.held_item.is_empty() else null
	_line(screen, holder, 6, 0, screen._word("item"))
	_line(
		screen,
		holder,
		6,
		1,
		"",
		screen._label(item.name) if item != null else screen._word("no_item")
	)
	_text(screen, holder, Vector2(13, 138), 294, screen.memo())


static func _stats(screen: WgSummaryScreen, holder: Node) -> void:
	var pokemon := screen.pokemon
	var nature: WgNature = pokemon.nature_data()
	_text(
		screen,
		holder,
		Vector2(WgSummaryScreen.COLUMNS[0], WgSummaryScreen.FIRST_LINE),
		WgSummaryScreen.COLUMNS[1] + WgSummaryScreen.COLUMN_WIDTH - WgSummaryScreen.COLUMNS[0],
		screen._label(
			screen.texts_used["nature"],
			{"nature": screen._label(nature.name) if nature != null else ""}
		)
	)
	var most := maxi(pokemon.max_hp(), 1)
	_line(screen, holder, 1, 0, screen._word("hp"), "%d/%d" % [pokemon.hp, most])
	_bar(
		screen,
		holder,
		Vector2(
			WgSummaryScreen.COLUMNS[0], WgSummaryScreen.FIRST_LINE + 2 * WgSummaryScreen.LINE - 2
		),
		WgSummaryScreen.COLUMN_WIDTH,
		float(pokemon.hp) / most,
		Color(0.3, 0.8, 0.35)
	)
	_numbers(screen, holder, 1, &"hp")
	for at in WgSummaryScreen.STATS.size():
		var stat := WgSummaryScreen.STATS[at]
		var raised := nature != null and nature.factor(stat) > 100
		var lowered := nature != null and nature.factor(stat) < 100
		var label := screen._word(String(stat)) + (" ▲" if raised else (" ▼" if lowered else ""))
		var made := _line(screen, holder, at + 2, 0, label, str(pokemon.stat(stat)))
		if raised or lowered:
			made.modulate = (
				screen._config().raised_color if raised else screen._config().lowered_color
			)
		_numbers(screen, holder, at + 2, stat)
	var ability: WgAbility = (
		screen.abilities.find(pokemon.ability)
		if screen.abilities != null and not pokemon.ability.is_empty()
		else null
	)
	var ability_name := screen._label(ability.name) if ability != null else ""
	var said := screen._word("ability")
	_text(
		screen,
		holder,
		Vector2(13, 138),
		294,
		(
			"%s : %s" % [said, ability_name]
			if not said.ends_with(":")
			else "%s %s" % [said, ability_name]
		)
	)
	_text(
		screen,
		holder,
		Vector2(13, 154),
		294,
		screen._label(ability.description) if ability != null else ""
	)


## A stat's EVs and IVs, beside its line.
static func _numbers(screen: WgSummaryScreen, holder: Node, line: int, stat: StringName) -> void:
	var y := WgSummaryScreen.FIRST_LINE + line * WgSummaryScreen.LINE
	_text(
		screen,
		holder,
		Vector2(216, y),
		44,
		screen._label(screen.texts_used["evs"], {"value": screen.pokemon.evs.get(stat, 0)})
	)
	_text(
		screen,
		holder,
		Vector2(262, y),
		44,
		screen._label(screen.texts_used["ivs"], {"value": screen.pokemon.ivs.get(stat, 0)})
	)


## Moves: the four moves, their type and PP, the move under the cursor's
## details.
static func _moves(screen: WgSummaryScreen, holder: Node) -> void:
	var pokemon := screen.pokemon
	_list_moves(screen, holder, false)
	if pokemon.moves.is_empty():
		return
	var cursor := clampi(screen.move_cursor, 0, pokemon.moves.size() - 1)
	var move: WgMove = screen._move(pokemon.moves[cursor].move)
	if move == null:
		return
	_line(screen, holder, 0, 0, screen._word("type"), ", ".join(_type_names(screen, [move.type])))
	_line(
		screen,
		holder,
		1,
		0,
		screen._word("category"),
		screen._word(["physical", "special", "status"][move.category])
	)
	_line(
		screen,
		holder,
		2,
		0,
		screen._word("power"),
		str(move.power) if move.power > 0 else screen._word("none")
	)
	_line(
		screen,
		holder,
		3,
		0,
		screen._word("accuracy"),
		str(move.accuracy) if move.accuracy > 0 else screen._word("none")
	)
	_wide_text(screen, holder, 4, screen._label(move.description))


## Contest: the moves, their condition and PP; while picking, the move under
## the cursor's condition, appeal, jamming and what it does in contests,
## else the Pokémon's conditions and sheen.
static func _contest(screen: WgSummaryScreen, holder: Node) -> void:
	var pokemon := screen.pokemon
	_list_moves(screen, holder, true)
	if not screen.picking:
		for at in WgSummaryScreen.CONDITIONS.size():
			var condition := WgSummaryScreen.CONDITIONS[at]
			_line(
				screen,
				holder,
				at,
				0,
				screen._word(String(condition)),
				str(pokemon.conditions.get(condition, 0))
			)
		_line(
			screen,
			holder,
			WgSummaryScreen.CONDITIONS.size(),
			0,
			screen._word("sheen"),
			str(pokemon.conditions.get(&"sheen", 0))
		)
		return
	var cursor := clampi(screen.move_cursor, 0, pokemon.moves.size() - 1)
	var move: WgMove = screen._move(pokemon.moves[cursor].move)
	if move == null:
		return
	_line(
		screen,
		holder,
		0,
		0,
		screen._word("condition"),
		_condition_word(screen, move.contest_condition)
	)
	_line(screen, holder, 1, 0, screen._word("appeal"), str(move.appeal))
	_line(screen, holder, 2, 0, screen._word("jam"), str(move.jam))
	_wide_text(screen, holder, 3, screen._label(move.contest_description))


## A move's contest condition's word; empty for none.
static func _condition_word(screen: WgSummaryScreen, condition: StringName) -> String:
	return screen._word(String(condition)) if condition in WgSummaryScreen.CONDITIONS else ""


## Ribbons: the rows shown, a ribbon's name each, the picked one marked
## and the title's with a star; the picked one's name, description and
## title; or that it has none.
static func _ribbons(screen: WgSummaryScreen, holder: Node) -> void:
	var pokemon := screen.pokemon
	if pokemon.ribbons.is_empty():
		_text(
			screen,
			holder,
			Vector2(
				WgSummaryScreen.COLUMNS[0], WgSummaryScreen.FIRST_LINE + 2 * WgSummaryScreen.LINE
			),
			2 * WgSummaryScreen.COLUMN_WIDTH,
			screen._word("no_ribbons")
		)
		return
	for at in WgSummaryScreen.RIBBON_COLUMNS * WgSummaryScreen.RIBBON_ROWS:
		var shown := screen.ribbon_offset + at
		if shown >= pokemon.ribbons.size():
			break
		var ribbon := screen.ribbon_of(pokemon.ribbons[shown])
		var marks := (
			("> " if shown == screen.ribbon_cursor else "")
			+ ("* " if pokemon.title_ribbon == pokemon.ribbons[shown] else "")
		)
		_text(
			screen,
			holder,
			Vector2(
				WgSummaryScreen.COLUMNS[at % 2],
				WgSummaryScreen.FIRST_LINE + floori(at / 2.0) * WgSummaryScreen.LINE
			),
			WgSummaryScreen.COLUMN_WIDTH,
			(
				marks
				+ (screen._label(ribbon.name) if ribbon != null else String(pokemon.ribbons[shown]))
			)
		)
	var picked := screen.picked_ribbon()
	if picked == null:
		return
	_text(screen, holder, Vector2(13, 138), 294, screen._label(picked.name))
	_text(screen, holder, Vector2(13, 154), 294, screen._label(picked.description))
	_text(screen, holder, Vector2(13, 186), 294, screen.title_line(picked))


## The four moves, each its name, type (its contest condition on Contest)
## and PP; the one under the cursor marked while picking or choosing.
static func _list_moves(screen: WgSummaryScreen, holder: Node, contest: bool) -> void:
	var pokemon := screen.pokemon
	var places := WgSummaryScreen.MOVE_PLACES
	for at in pokemon.moves.size():
		var slot := pokemon.moves[at]
		var move: WgMove = screen._move(slot.move)
		var place := places[at] if at < places.size() else places[0]
		var marked := (screen.picking or screen.choosing_move) and at == screen.move_cursor
		var shown := _text(
			screen,
			holder,
			place,
			150,
			(
				"%s%s"
				% [
					"> " if marked else "",
					screen._label(move.name) if move != null else String(slot.move)
				]
			)
		)
		if at == screen.move_held:
			shown.modulate = Color(0.5, 0.95, 0.5)
		var kind := ""
		if move != null:
			kind = (
				_condition_word(screen, move.contest_condition)
				if contest
				else ", ".join(_type_names(screen, [move.type]))
			)
		_text(screen, holder, place + Vector2(0, 14), 70, kind)
		_text(
			screen,
			holder,
			place + Vector2(70, 14),
			80,
			"%s %d/%d" % [screen._word("pp"), slot.pp, slot.max_pp]
		)


static func _type_names(screen: WgSummaryScreen, ids: Array) -> Array[String]:
	var names: Array[String] = []
	for id: Variant in ids:
		var type: WgType = screen.types.find(StringName(str(id))) if screen.types != null else null
		names.append(screen._label(type.name) if type != null else String(id))
	return names


## A line of the grid: `label` left in its column, `value` right; the
## label's `Label`, else the value's.
static func _line(
	screen: WgSummaryScreen, holder: Node, line: int, column: int, label: String, value := ""
) -> Label:
	var at := Vector2(
		WgSummaryScreen.COLUMNS[column], WgSummaryScreen.FIRST_LINE + line * WgSummaryScreen.LINE
	)
	var made: Label = null
	if not label.is_empty():
		made = _text(screen, holder, at, WgSummaryScreen.COLUMN_WIDTH, label)
	if not value.is_empty():
		var right := _text(screen, holder, at, WgSummaryScreen.COLUMN_WIDTH, value)
		right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if made == null:
			made = right
	return made


## A text over both columns of the grid, from line `line`.
static func _wide_text(screen: WgSummaryScreen, holder: Node, line: int, text: String) -> void:
	_text(
		screen,
		holder,
		Vector2(
			WgSummaryScreen.COLUMNS[0], WgSummaryScreen.FIRST_LINE + line * WgSummaryScreen.LINE
		),
		WgSummaryScreen.COLUMNS[1] + WgSummaryScreen.COLUMN_WIDTH - WgSummaryScreen.COLUMNS[0],
		text
	)


## The page's next label, kept or made once, set as a fresh one would be.
static func _text(
	screen: WgSummaryScreen, holder: Node, at: Vector2, width: float, text: String
) -> Label:
	if screen._labels_used == screen._labels.size():
		var made := Label.new()
		made.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		holder.add_child(made)
		screen._labels.append(made)
	var label := screen._labels[screen._labels_used]
	screen._labels_used += 1
	label.visible = true
	label.position = at
	label.size = Vector2(width, WgSummaryScreen.LINE)
	label.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
		if width > WgSummaryScreen.COLUMN_WIDTH
		else TextServer.AUTOWRAP_OFF
	)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.modulate = Color.WHITE
	label.text = text
	return label


## The page's next bar, kept or made once.
static func _bar(
	screen: WgSummaryScreen, holder: Node, at: Vector2, width: float, rate: float, color: Color
) -> void:
	if screen._bars_used == screen._bars.size():
		var back := ColorRect.new()
		back.color = Color(0.1, 0.1, 0.1)
		back.add_child(ColorRect.new())
		holder.add_child(back)
		screen._bars.append(back)
	var bar := screen._bars[screen._bars_used]
	screen._bars_used += 1
	bar.visible = true
	bar.position = at
	bar.size = Vector2(width, 3)
	var fill := bar.get_child(0) as ColorRect
	fill.size = Vector2(ceilf(width * clampf(rate, 0.0, 1.0)), 3)
	fill.color = color
