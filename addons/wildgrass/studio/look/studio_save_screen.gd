## Studio's save screen (feature 27, step 8): the engine's save screen
## (`WgSaveScreen`, feature 9) drawn as the reference draws it, on 320 ×
## 240: the drifting background, the header `load/frame_save`, the row of
## save cards (`studio_save_cards.gd`) the files show, the game's file in
## the middle; left and right move along it when the game may be written
## in any file (else the buzzer). Confirm writes the game there, asking
## first as its switches say (`ask_to_save`, `ask_to_overwrite`) on the
## frame's bottom line, Yes and No in button windows, as the bag asks; the
## game saved (`say_saved`) or not, the bottom line says so. Cancel closes.
class_name WgStudioSaveScreen
extends WgSaveScreen

signal _picked(slot: int)
signal _told

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Cards := preload("res://addons/wildgrass/studio/look/studio_save_cards.gd")

## The answers' windows: their right edge, their bottom, above the bottom
## line.
const CHOICES_RIGHT := 318.0
const CHOICES_BOTTOM := 215.0

@export_group("Studio texts")
## A game's card's title; `{slot}`.
@export var card_title_text := "wg.slots.card_title"
## A damaged file's card.
@export var damaged_title_text := "wg.slots.damaged_title"
## A free slot's card.
@export var new_card_text := "wg.slots.new_game"
@export var badges_text := "wg.slots.badges"
@export var pokedex_text := "wg.slots.pokedex"
@export var time_text := "wg.slots.time"
## The keys' words: save, quit.
@export var key_save_text := "wg.save.key_save"
@export var key_quit_text := "wg.slots.key_quit"
## The answers asked.
@export var yes_text := "wg.yes"
@export var no_text := "wg.no"

var look: WgStudioLookConfig
var cards: _Cards

var _frame: _Frame
var _choosing := false
## Seconds the bottom line still says the game saved; a failure waits for
## a key (`_reading`).
var _telling := 0.0
var _reading := false


static func _prepare(services: WgServices) -> void:
	_Cards.prepare(services)


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_frame.add_background(self)
	_frame.sprite(self, "load/frame_save", Vector2.ZERO).name = "Header"
	cards = (
		_Cards
		. new(
			look,
			_frame,
			services,
			{
				"title": card_title_text,
				"damaged": damaged_title_text,
				"new": new_card_text,
				"badges": badges_text,
				"pokedex": pokedex_text,
				"time": time_text,
			}
		)
	)
	cards.build(self)
	cards.listen(_point_card, _click_card)
	_frame.add_keys(self, [key_save_text, null, null, key_quit_text])
	_frame.add_asking(self)
	super._on_open(args)
	if not is_closed():
		cards.slots = _Cards.card_slots(save)
		var at := cards.slots.find(save.slot if save.slot > 0 else save.first_empty())
		cards.index = maxi(at, 0)
		cards.fill()


func _process(delta: float) -> void:
	_frame.advance(delta)
	if cards != null:
		cards.advance(delta)
	if _telling > 0.0:
		_telling -= delta
		if _telling <= 0.0:
			_told.emit()


func _on_input(event: InputEvent) -> bool:
	if _frame != null and _frame.handle(event, dialogue, self):
		return true
	if _reading and (dialogue.is_action(event, "confirm") or dialogue.is_action(event, "cancel")):
		_reading = false
		_told.emit()
		return true
	if not _choosing:
		return false
	if cards.is_moving():
		return true
	if dialogue.is_action(event, "confirm"):
		_choose(cards.selected())
	elif dialogue.is_action(event, "cancel"):
		# The reference's decision sound, not the cancel one.
		take_quietly()
		if services.audio != null:
			services.audio.play(&"confirm")
		_choose(0)
	elif dialogue.is_action(event, "left") or dialogue.is_action(event, "right"):
		if not save.config().save_anywhere:
			take_quietly()
			if services.audio != null:
				services.audio.play(&"buzzer")
		else:
			cards.move(-1 if dialogue.is_action(event, "left") else 1)
	else:
		return false
	return true


func _takes_pointer_keys() -> bool:
	return true


## The cards are a row: the wheel goes left and right.
func _pointer_key(key: String) -> String:
	return {"up": "left", "down": "right"}.get(key, key)


## The pointer over the card at `place`, 0 the middle one, while a file is
## chosen: as the cards' `pointer_act()` says.
func _point_card(place: int) -> void:
	_pointer_on(place, false)


## A click on the card at `place`: as the cards' `pointer_act()` says; the
## row stays with the game's file unless it may be written in any.
func _click_card(place: int) -> void:
	_pointer_on(place, true)


func _pointer_on(place: int, clicked: bool) -> void:
	if (
		not _choosing
		or is_closed()
		or cards.is_moving()
		or cards.state_of(cards.index + place) == _Cards.State.HIDDEN
	):
		return
	var act := _Cards.pointer_act(place, clicked)
	if act["step"] != 0:
		if not save.config().save_anywhere:
			if clicked:
				_play(&"buzzer")
			return
		cards.move(act["step"])
		_play(&"cursor")
	if act["confirm"]:
		_play(&"confirm")
		_choose(cards.selected())


func _play(role: StringName) -> void:
	if services.audio != null:
		services.audio.play(role)


## The file chosen on the cards, 0 if cancelled.
func _choose_file(_current: int) -> int:
	_choosing = true
	return await _picked


func _choose(slot: int) -> void:
	_choosing = false
	_picked.emit(slot)


## Asks on the bottom line, Yes and No against the right above it, cancel
## saying no.
func _confirm(text: String) -> bool:
	return await _frame.ask(text, [yes_text, no_text], {}, 1, _choices_place) == 0


## Says it on the bottom line: saved, `saved_seconds`; a failure, until
## confirm or cancel; left there as the screen closes.
func _tell(text: String, written: bool) -> void:
	_frame.show_line(texts.label(text))
	if written:
		_telling = saved_seconds
	else:
		_reading = true
	# Left said while the screen goes.
	await _told


func _choices_place(size: Vector2) -> Vector2:
	return Vector2(CHOICES_RIGHT - size.x, CHOICES_BOTTOM - size.y)
