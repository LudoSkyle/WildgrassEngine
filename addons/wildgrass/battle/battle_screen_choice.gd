## The battle screen's choice (feature 33): the menu beside "What will
## {pokemon} do?", the moves, and in a double (step 8) the target, for each
## of the player's Pokémon on the field in turn; Cancel on the menu takes
## back the one before's. Each takes the screen; it holds nothing.
extends RefCounted

const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const _ScreenBounce := preload("res://addons/wildgrass/battle/battle_screen_bounce.gd")
const _ScreenParty := preload("res://addons/wildgrass/battle/battle_screen_party.gd")
const _ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")
const _ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")
const _ScreenDescription := preload("res://addons/wildgrass/battle/battle_screen_description.gd")
const _ScreenLastItem := preload("res://addons/wildgrass/battle/battle_screen_last_item.gd")
const _ScreenMega := preload("res://addons/wildgrass/battle/battle_screen_mega.gd")
const _ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")
const _ScreenRotationChoice := preload(
	"res://addons/wildgrass/battle/battle_screen_rotation_choice.gd"
)

## A triple's targets in the engine's look: three columns, each this far
## from the one before, its label this wide.
const TRIPLE_COLUMN := 100.0
const TRIPLE_LABEL := 88.0


## The player chooses until the logic has their actions (or the battle
## ends); in a trainer's battle, the party balls show meanwhile.
static func choose(screen: WgBattleScreen) -> void:
	var battle := screen.battle
	_ScreenTrainer.balls(screen, true)
	_ScreenBars.choosing(screen)
	while not screen._freed and not battle.is_over() and not battle.has_chosen():
		var own: WgBattler = battle.needs().get("battler")
		screen._choosing = own
		# It bounces while its menu, its moves or its target show.
		var bounce := _ScreenBounce.new(screen, own)
		bounce.start()
		var chosen: int = await _menu(screen, own.name())
		if chosen != 0:
			bounce.stop()
		if chosen == -1:
			if battle.take_back():
				screen._sound(&"cancel")
				await screen._way_out(screen.menu)
			continue
		# The menu leaves first, as the reference's.
		await screen._way_out(screen.menu)
		match chosen:
			0:
				await _fight(screen, own, bounce)
			1:
				await _ScreenParty.bag(screen)
			_ScreenLastItem.PICKED:
				await _ScreenParty.use(screen, _ScreenLastItem.item_of(screen))
			_ScreenLastItem.SHIFTED:
				await screen._play(battle.choose(WgBattleChoice.shift()))
			2:
				# Held in, the party screen says so first, as the reference's.
				var held := _BattleAi.held_unsaid(battle, own)
				var index := await _ScreenParty.party(
					screen, false, own.party_index if held else -1
				)
				if index >= 0:
					await screen._play(battle.choose(WgBattleChoice.switch_to(index)))
			3:
				await screen._play(battle.choose(WgBattleChoice.run()))
	_ScreenTrainer.balls(screen, false)


## The moves, then the target: Cancel on the target goes back to the
## moves, on the moves to the menu. The Mega button asked goes with the
## move (step 11). A move refused (no PP left) leaves the
## moves shown. `bounce` goes on from the menu through the moves, starts
## again for the target, as the reference's.
static func _fight(screen: WgBattleScreen, own: WgBattler, bounce: _ScreenBounce) -> void:
	while _ScreenParty.still(screen, own):
		bounce.start()
		var move := await _move(screen, own)
		bounce.stop()
		if move < 0:
			return
		var target := await _target(screen, own, move, bounce)
		if target.is_empty():
			continue
		var choice := WgBattleChoice.use(move, target[0], target[1])
		choice.mega = screen.mega_asked
		choice.rotate = _ScreenRotationChoice.way(screen)
		await screen._play(screen.battle.choose(choice))


## The menu beside "What will {pokemon} do?", `who` its name; the entry
## chosen, -1 if cancelled.
static func _menu(screen: WgBattleScreen, who: String) -> int:
	screen._node(screen.moves_panel).visible = false
	screen._node(screen.targets_panel).visible = false
	screen._node(screen.message).visible = false
	screen._set_text(screen.prompt, screen._label(screen.what_will_text, {"pokemon": who}))
	screen._node(screen.prompt).visible = true
	screen._node(screen.menu).visible = true
	screen._show_box(true)
	screen._show_cursor(screen.menu_cursor, screen.menu_labels, screen._menu_at)
	screen._show_menu()
	screen.phase = &"menu"
	var chosen: int = await screen._await(screen.picked)
	screen.phase = &"playing"
	return chosen


## The moves, the cursor on the one this Pokémon chose last (the first at
## its first choice); the one chosen, -1 if cancelled. With no PP left at
## all, the logic struggles: none is asked, but in a rotation battle
## (`battle_screen_rotation_choice.gd`), where another's may be.
static func _move(screen: WgBattleScreen, own: WgBattler) -> int:
	if screen.battle.usable_moves(own).is_empty() and not screen.battle.setup.rotation:
		return 0
	screen._move_at = clampi(screen._moves_chosen.get(own, 0), 0, own.moves.size() - 1)
	for at in 4:
		var slot: WgMoveSlot = own.moves[at] if at < own.moves.size() else null
		var move: WgMove = screen._find_move(slot.move) if slot != null else null
		screen._set_text(
			screen.move_labels[at],
			(
				screen._label(move.name)
				if move != null
				else ("-" if slot == null else String(slot.move))
			)
		)
	screen._node(screen.prompt).visible = false
	screen._node(screen.menu).visible = false
	screen._node(screen.message).visible = false
	screen._node(screen.moves_panel).visible = true
	screen._show_box(true)
	screen._show_move(own)
	_ScreenMega.reset(screen, own)
	_ScreenRotationChoice.open(screen, own)
	screen.phase = &"moves"
	var chosen: int = await screen._await(screen.picked)
	screen.phase = &"playing"
	if chosen >= 0 and screen._choosing == own:
		screen._moves_chosen[own] = chosen
	_ScreenRotationChoice.close(screen, own)
	await screen._way_out(screen.moves_panel)
	screen._node(screen.moves_panel).visible = false
	return chosen


## The cursor on the move under it, its PP and type beside.
static func show_move(screen: WgBattleScreen, own: WgBattler) -> void:
	screen._show_cursor(screen.move_cursor, screen.move_labels, screen._move_at)
	var slot: WgMoveSlot = (
		own.moves[screen._move_at] if screen._move_at < own.moves.size() else null
	)
	var move: WgMove = screen._find_move(slot.move) if slot != null else null
	var type := type_name(screen, move) if move != null else ""
	screen._set_text(
		screen.move_info,
		(
			"%s\n%s" % [screen._label(screen.pp_text, {"pp": slot.pp, "max": slot.max_pp}), type]
			if slot != null
			else ""
		)
	)


## The name of `move`'s type, its id if the game does not know it.
static func type_name(screen: WgBattleScreen, move: WgMove) -> String:
	var types := screen.types
	var found: Variant = types.find(move.type) if types != null else null
	return screen._label(found.name) if found is WgType else String(move.type)


## The target of `own`'s move `index`, `[side, position]`; [] if
## cancelled. Asked in a double or a triple when the move may hit more
## than one (step 8): the box's grid, the Pokémon it cannot reach dimmed, a
## place with none standing empty; else the only one, or the foe in front.
static func _target(
	screen: WgBattleScreen, own: WgBattler, index: int, bounce: _ScreenBounce
) -> Array[int]:
	var battle := screen.battle
	var slot: WgMoveSlot = own.moves[index] if index < own.moves.size() else null
	var move: WgMove = screen._find_move(slot.move) if slot != null else null
	# A move the game's data lacks (null): none to ask, the foe in front.
	var choosable := battle.choosable_targets(own, move)
	if choosable.size() <= 1:
		var only: WgBattler = choosable[0] if not choosable.is_empty() else null
		var place: Array[int] = [1, 0]
		if only != null:
			place = [only.side, only.position]
		return place
	screen._targets = choosable
	screen._target_at = _ScreenPlaces.grid_place(screen, choosable[0])
	screen._show_targets(move)
	screen._node(screen.prompt).visible = false
	screen._node(screen.menu).visible = false
	screen._node(screen.message).visible = false
	screen._node(screen.targets_panel).visible = true
	screen._show_cursor(screen.target_cursor, _ScreenPlaces.grid_labels(screen), screen._target_at)
	screen.phase = &"targets"
	bounce.start()
	var chosen: int = await screen._await(screen.picked)
	bounce.stop()
	screen.phase = &"playing"
	screen._node(screen.targets_panel).visible = false
	var place: Array[int] = []
	if chosen >= 0:
		place = [
			_ScreenPlaces.grid_side(screen, chosen), _ScreenPlaces.grid_position(screen, chosen)
		]
	return place


## The targets' labels: each place's Pokémon standing there, the ones the
## move cannot reach dimmed; a triple's in three columns, its third
## places' labels shown.
static func show_targets(screen: WgBattleScreen) -> void:
	var labels := _ScreenPlaces.grid_labels(screen)
	var row := _ScreenPlaces.row(screen)
	for at in labels.size():
		var battler := screen.battle.active(
			_ScreenPlaces.grid_side(screen, at), _ScreenPlaces.grid_position(screen, at)
		)
		var standing := battler != null and battler.is_alive()
		screen._set_text(labels[at], screen._label(battler.name()) if standing else "")
		var label := screen._node(labels[at])
		label.modulate = Color.WHITE if battler in screen._targets else screen.unreachable
		label.visible = true
		if row == 3 and label is Control:
			var placed := label as Control
			var first := screen._node(labels[0 if at < row else row]) as Control
			placed.position.x = first.position.x + TRIPLE_COLUMN * (at % row)
			placed.size.x = TRIPLE_LABEL


## The place `at` of the menu's, the moves' or the targets' 2×2 grid the
## cursor goes to on `event`; -1: none.
static func grid_step(screen: WgBattleScreen, at: int, event: InputEvent) -> int:
	if screen.dialogue.is_action(event, "left") or screen.dialogue.is_action(event, "right"):
		return at ^ 1
	if screen.dialogue.is_action(event, "up") or screen.dialogue.is_action(event, "down"):
		return at ^ 2
	return -1


## The player's keys on the menu, the moves or the targets.
static func input(screen: WgBattleScreen, event: InputEvent) -> void:
	var dialogue := screen.dialogue
	var confirm := dialogue.is_action(event, "confirm")
	var cancel := dialogue.is_action(event, "cancel")
	match screen.phase:
		&"menu", &"last_item":
			if screen.phase == &"last_item" or screen._node(screen.box).visible:
				# The last item's key, or the last item shown: no more.
				if _ScreenLastItem.input(screen, event):
					return
			if not screen._node(screen.box).visible:
				# The player's bars shown: Y, Confirm or Cancel back to the menu,
				# as the reference's.
				if confirm or cancel or _bars_key(screen, event):
					_ScreenBars.own(screen, false)
			elif _bars_key(screen, event):
				_ScreenBars.own(screen, true)
			elif confirm:
				screen._sound(&"confirm")
				screen.picked.emit(screen._menu_at)
			elif cancel:
				screen.picked.emit(-1)
			elif _moved(screen, event, &"menu"):
				screen._show_cursor(screen.menu_cursor, screen.menu_labels, screen._menu_at)
		&"moves", &"description":
			# The description's key, or the description shown: no more.
			if _ScreenDescription.input(screen, event):
				return
			var own := screen._choosing
			if screen.phase == &"moves" and _ScreenMega.is_key(screen, event):
				_ScreenMega.toggle(screen, own)
			elif confirm:
				screen._sound(&"confirm")
				screen.picked.emit(screen._move_at)
			elif cancel:
				screen._sound(&"cancel")
				screen.picked.emit(-1)
			elif screen.phase == &"moves" and _ScreenRotationChoice.input(screen, event):
				pass
			elif _moved(screen, event, &"moves"):
				screen._show_move(own)
		&"targets":
			if confirm:
				screen._sound(&"confirm")
				screen.picked.emit(screen._target_at)
			elif cancel:
				screen._sound(&"cancel")
				screen.picked.emit(-1)
			elif _moved(screen, event, &"targets"):
				screen._show_cursor(
					screen.target_cursor, _ScreenPlaces.grid_labels(screen), screen._target_at
				)


## Whether `event` is the `battle` config's `bars_action` (step 8): the
## box hidden, the player's bars are seen.
static func _bars_key(screen: WgBattleScreen, event: InputEvent) -> bool:
	var action := screen.battle.config.bars_action
	return not action.is_empty() and InputMap.has_action(action) and event.is_action_pressed(action)


## Moves the cursor of the menu, the moves or the targets (the screen's
## `_next_place()`); true if it moved. A target it cannot reach: the buzzer.
static func _moved(screen: WgBattleScreen, event: InputEvent, what: StringName) -> bool:
	var at: int = (
		screen._menu_at
		if what == &"menu"
		else (screen._move_at if what == &"moves" else screen._target_at)
	)
	var to := screen._next_place(what, at, event)
	if to < 0:
		return false
	match what:
		&"menu":
			if to >= 4:
				return false
			screen._menu_at = to
		&"moves":
			if to >= screen._choosing.moves.size():
				return false
			screen._move_at = to
		_:
			var there := screen.battle.active(
				_ScreenPlaces.grid_side(screen, to), _ScreenPlaces.grid_position(screen, to)
			)
			if there == null or there not in screen._targets:
				screen._sound(&"buzzer")
				return false
			screen._target_at = to
	screen._sound(&"cursor")
	return true
