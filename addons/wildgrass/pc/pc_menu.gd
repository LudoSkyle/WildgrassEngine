## What the PC asks as it opens (`Wildgrass.pc.open()`), in the message box:
## the Pokémon's boxes, the items, a game's own lines, or to log off. With no
## item storage and no line of the game's, it asks nothing and opens the
## boxes. A map changing, the way back to the title or the message box closed
## under it ends it.
extends RefCounted

const _Entries := preload("res://addons/wildgrass/menu/entries.gd")
const _Lists := preload("res://addons/wildgrass/pc/pc_lists.gd")

const WHAT_TEXT := "wg.pc.what"
const POKEMON_CHOICE := "wg.pc.boxes"
const ITEMS_CHOICE := "wg.pc.items"
const LOG_OFF_CHOICE := "wg.pc.log_off"
const ITEMS_TEXT := "wg.pc.items_what"
const BACK_CHOICE := "wg.back"
## The choices of the items, each its bag screen's mode, and what is said
## with nothing to list.
const ITEM_CHOICES: Array[Dictionary] = [
	{"mode": _Lists.DEPOSIT, "text": "wg.pc.deposit", "nothing": "wg.pc.nothing_to_deposit"},
	{"mode": _Lists.WITHDRAW, "text": "wg.pc.withdraw", "nothing": "wg.pc.nothing_stored"},
	{"mode": _Lists.TOSS, "text": "wg.bag.toss", "nothing": "wg.pc.nothing_to_toss"},
]

## Given by the engine.
var screens: WgScreensService
var dialogue: WgDialogueService
var audio: WgAudioService

## Held weakly: the PC holds this menu.
var _pc: WeakRef
var _bag: WgBagService
var _entries: _Entries
var _is_open := false
## True once what is open was ended from outside: nothing more is asked.
var _cut := false


func _init(pc: WgPcService, bag: WgBagService) -> void:
	_pc = weakref(pc)
	_bag = bag


## Ends with the map: changed, or dropped as the game goes back to its title.
func follow(maps: WgMapsService, story: WgStoryService) -> void:
	maps.covered.connect(_end)
	maps.cleared.connect(_end)
	_entries = _Entries.new(story)
	_entries.add(&"pokemon", POKEMON_CHOICE, _open_boxes, "", &"")
	_entries.add(&"items", ITEMS_CHOICE, _ask_items, "!bag_locked", &"", _stores_items)


func add(
	id: StringName, text: String, act: Callable, condition: String, before: StringName
) -> void:
	_entries.add(id, text, act, condition, before)


func remove(id: StringName) -> bool:
	return _entries.remove(id)


func ids() -> Array[StringName]:
	return _entries.ids()


## Opens the PC and waits until the player leaves it. Asking, it plays its
## sounds once each, whatever is opened from it; opened again meanwhile,
## nothing. Asking nothing, the boxes play their own.
func open() -> void:
	if not _asks():
		await _show(&"boxes")
		return
	if _is_open:
		return
	_is_open = true
	_cut = false
	_play(&"pc_on")
	await _ask_what()
	_play(&"pc_off")
	_is_open = false


## False with the boxes alone to open.
func _asks() -> bool:
	if _stores_items():
		return true
	var shown := _entries.shown()
	return shown.size() != 1 or shown[0]["callable"] != _open_boxes


func _ask_what() -> void:
	var at := 0
	while not _cut:
		var shown := _entries.shown()
		var choices: Array = shown.map(func(entry: Dictionary) -> String: return entry["text"])
		choices.append(LOG_OFF_CHOICE)
		at = await _ask(WHAT_TEXT, choices, at)
		if _cut or at >= shown.size():
			return
		var act: Callable = shown[at]["callable"]
		var leaves: Variant = await act.call() if act.is_valid() else false
		if leaves is bool and leaves:
			return


func _ask_items() -> void:
	var choices: Array = ITEM_CHOICES.map(func(choice: Dictionary) -> String: return choice["text"])
	choices.append(BACK_CHOICE)
	var at := 0
	while not _cut:
		at = await _ask(ITEMS_TEXT, choices, at)
		if _cut or at >= ITEM_CHOICES.size():
			return
		var mode: StringName = ITEM_CHOICES[at]["mode"]
		var pc := _pc.get_ref() as WgPcService
		if _Lists.any(mode, _Lists.pockets(mode, pc, _bag), pc, _bag):
			await _show(&"bag", {"mode": mode})
		else:
			await dialogue.say(ITEM_CHOICES[at]["nothing"])
			_cut = _cut or not dialogue.is_open()


func _open_boxes() -> void:
	await _show(&"boxes", {"start_sound": false, "end_sound": false})


## Asks `text`, the cursor on `at`; the last choice is the cancel key's.
func _ask(text: String, choices: Array, at: int) -> int:
	var last := choices.size() - 1
	var picked := await dialogue.ask(text, choices, {"cancel": last, "default": mini(at, last)})
	# Answered, the box is still there; closed under the question, it is not.
	_cut = _cut or not dialogue.is_open()
	return picked


func _show(screen_name: StringName, args := {}) -> void:
	var screen := screens.open(screen_name, args)
	if screen != null and not screen.is_closed():
		await screen.closed


func _stores_items(_subject: Variant = null) -> bool:
	return (_pc.get_ref() as WgPcService).config().item_storage


func _end() -> void:
	_cut = true


func _play(role: StringName) -> void:
	if audio != null:
		audio.play(role)
