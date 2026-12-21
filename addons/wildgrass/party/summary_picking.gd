## The summary's keys while something is picked (feature 26): moves put in
## another order on Moves and Contest, a move chosen for an item, a ribbon
## whose title is given or taken back. Every look's: it moves the screen's
## cursors, then has the screen show its page. Holds nothing.
extends RefCounted


## Keys while choosing a move for an item: the cursor moves as when
## picking; confirm closes with the move under it, or says that the item
## can't help it and stays (no move: the same); cancel closes with none.
static func choose_input(screen: WgSummaryScreen, event: InputEvent) -> bool:
	var dialogue := screen.dialogue
	if dialogue.is_action(event, "cancel"):
		screen.close()
	elif dialogue.is_action(event, "confirm"):
		if screen.pokemon.moves.is_empty() or not screen.can_help(screen.move_cursor):
			dialogue.say(screen.refused_text)
			return true
		screen.chosen_move = screen.move_cursor
		screen.close()
	elif _cursor_input(screen, event):
		screen._show_page()
	else:
		return false
	return true


## Keys while moves are picked: confirm holds the move under the cursor,
## then swaps it with the one held; cancel lets the held move go, else
## stops picking.
static func pick_input(screen: WgSummaryScreen, event: InputEvent) -> bool:
	var dialogue := screen.dialogue
	if dialogue.is_action(event, "cancel"):
		if screen.move_held >= 0:
			screen.move_held = -1
		else:
			screen.picking = false
	elif dialogue.is_action(event, "confirm"):
		if screen.move_held < 0:
			screen.move_held = screen.move_cursor
		elif screen.move_held != screen.move_cursor:
			var moves := screen.pokemon.moves
			var held := moves[screen.move_held]
			moves[screen.move_held] = moves[screen.move_cursor]
			moves[screen.move_cursor] = held
			screen.move_held = -1
		else:
			screen.move_held = -1
	elif not _cursor_input(screen, event):
		return false
	screen._show_page()
	return true


## Left and right move the move cursor a move, round; up and down two, as
## the reference. False for another key.
static func _cursor_input(screen: WgSummaryScreen, event: InputEvent) -> bool:
	var dialogue := screen.dialogue
	var count := screen.pokemon.moves.size()
	var cursor := screen.move_cursor
	if dialogue.is_action(event, "left"):
		screen.move_cursor = count - 1 if cursor == 0 else cursor - 1
	elif dialogue.is_action(event, "right"):
		screen.move_cursor = 0 if cursor + 1 >= count else cursor + 1
	elif dialogue.is_action(event, "up"):
		screen.move_cursor = WgSummaryScreen.move_above(cursor, count)
	elif dialogue.is_action(event, "down"):
		screen.move_cursor = WgSummaryScreen.move_below(cursor, count)
	else:
		return false
	return true


## Keys while a ribbon is picked: left and right one ribbon, up and down a
## row, kept within the ribbons (a key that moves nothing is silent: the
## reference sounds the cursor all the same); the rows shown follow the
## cursor a row at a time, a row below it shown while there is one.
## Confirm gives the ribbon's title, or takes it back (none: the buzzer);
## cancel stops picking.
static func ribbon_input(screen: WgSummaryScreen, event: InputEvent) -> bool:
	if screen.dialogue.is_action(event, "cancel"):
		screen.picking_ribbon = false
		screen.ribbon_cursor = -1
		screen.ribbon_offset = 0
	elif screen.dialogue.is_action(event, "confirm"):
		_give_title(screen)
		return true
	else:
		var step := _ribbon_step(screen, event)
		if step == 0:
			return false
		var moved := clampi(screen.ribbon_cursor + step, 0, screen.pokemon.ribbons.size() - 1)
		if moved == screen.ribbon_cursor:
			screen.take_quietly()
			return true
		screen.ribbon_cursor = moved
		screen.ribbon_offset = WgSummaryScreen.rows_shown_from(moved, screen.ribbon_offset)
	screen._show_page()
	return true


## How far a key moves the ribbon cursor: 0 for a key that does not.
static func _ribbon_step(screen: WgSummaryScreen, event: InputEvent) -> int:
	var columns := WgSummaryScreen.RIBBON_COLUMNS
	for pair: Array in [["left", -1], ["right", 1], ["up", -columns], ["down", columns]]:
		if screen.dialogue.is_action(event, pair[0]):
			return pair[1]
	return 0


## The ribbon under the cursor becomes the Pokémon's title, or stops being
## it; a ribbon that gives none sounds the buzzer.
static func _give_title(screen: WgSummaryScreen) -> void:
	var ribbon := screen.picked_ribbon()
	if ribbon == null or not ribbon.gives_title():
		screen.take_quietly()
		screen._buzz()
		return
	var pokemon := screen.pokemon
	pokemon.title_ribbon = &"" if pokemon.title_ribbon == ribbon.id else ribbon.id
	screen._show_page()
