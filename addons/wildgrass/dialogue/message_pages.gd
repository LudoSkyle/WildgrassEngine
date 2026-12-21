## The message's lines shown a window at a time (feature 4): those that fit
## from the top line, up to a `[page]`, then the next page at once or the
## lines slid up a line. Each takes the box; it holds nothing.
extends RefCounted


## Goes on past the lines shown: slid up a line while the dialogue config
## scrolls and no `[page]` starts the next one; else the next page, at once.
static func next_page(box: WgMessageBox) -> void:
	var next := box._bottom + 1
	if (
		box.dialogue.config().advance == WgDialogueConfig.Advance.SCROLL
		and line_start(box, next) not in box._breaks
	):
		box.state = WgMessageBox.State.SCROLLING
		box._scroll_position = box._text.get_line_offset(box._top)
		box._scroll_target = box._text.get_line_offset(box._top + 1)
		return
	box._top = next
	open_window(box)
	_write_on(box)


## Slides the lines up; the scrollbar keeps whole pixels, the position its
## fraction.
static func scroll(box: WgMessageBox, delta: float) -> void:
	box._scroll_position = move_toward(
		box._scroll_position, box._scroll_target, box.dialogue.config().scroll_speed * delta
	)
	box._text.get_v_scroll_bar().value = box._scroll_position
	if box._scroll_position < box._scroll_target:
		return
	box._top += 1
	fit_window(box)
	_write_on(box)


## Shows the lines from `_top` on, scrolled to the top of the text.
static func open_window(box: WgMessageBox) -> void:
	fit_window(box)
	if box._lines > 0:
		box._text.scroll_to_line(box._top)


## The lines from `_top` that fit, up to a `[page]`.
static func fit_window(box: WgMessageBox) -> void:
	var text := box._text
	box._bottom = box._top
	if box._lines == 0:
		box._page_end = 0
		return
	var room := text.get_v_scroll_bar().page
	var start := text.get_line_offset(box._top)
	while box._bottom + 1 < box._lines:
		var next := box._bottom + 1
		if (
			line_start(box, next) in box._breaks
			or text.get_line_offset(next) + text.get_line_height(next) - start > room + 0.5
		):
			break
		box._bottom = next
	box._page_end = (
		box._total if box._bottom == box._lines - 1 else text.get_line_range(box._bottom).y
	)
	box._shown = maxi(box._shown, line_start(box, box._top))
	text.visible_characters = box._shown


## The first character of `line`.
static func line_start(box: WgMessageBox, line: int) -> int:
	return box._text.get_line_range(line).x


## Blank lines enough to fill the box below the last line.
static func padding(box: WgMessageBox) -> int:
	var text := box._text
	var line_height := maxf(text.get_line_height(0), 1.0) if box._lines > 0 else 1.0
	return ceili(text.get_v_scroll_bar().page / line_height) + 1


## Writing goes on in the lines now shown.
static func _write_on(box: WgMessageBox) -> void:
	box.state = WgMessageBox.State.WRITING
	box.dialogue.page_shown.emit()
	box._write(0.0)
