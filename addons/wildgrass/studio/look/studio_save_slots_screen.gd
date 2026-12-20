## Studio's load screen (feature 27, step 8): the engine's choice of a game
## (`WgSaveSlotsScreen`, feature 9) drawn as the reference draws it, on
## 320 × 240: the drifting background, the header `load/frame_load`, a row
## of save cards (`studio_save_cards.gd`) going round, left and right
## sliding it, and the quit key alone. Confirm plays the chosen game at
## once, or starts a new one on a free slot or a damaged file, asking
## nothing, as the reference.
class_name WgStudioSaveSlotsScreen
extends WgSaveSlotsScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Cards := preload("res://addons/wildgrass/studio/look/studio_save_cards.gd")

@export_group("Studio texts")
## A game's card's title; `{slot}`.
@export var card_title_text := "wg.slots.card_title"
## A damaged file's card.
@export var damaged_title_text := "wg.slots.damaged_title"
@export var badges_text := "wg.slots.badges"
@export var pokedex_text := "wg.slots.pokedex"
@export var time_text := "wg.slots.time"
## The quit key's word, the only key shown.
@export var key_quit_text := "wg.slots.key_quit"

var look: WgStudioLookConfig
var cards: _Cards

var _frame: _Frame


static func _prepare(services: WgServices) -> void:
	_Cards.prepare(services)


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_frame.add_background(self)
	_frame.sprite(self, "load/frame_load", Vector2.ZERO).name = "Header"
	cards = _Cards.new(look, _frame, services, words())
	cards.build(self)
	cards.listen(_point_card, _click_card)
	_frame.add_keys(self, [null, null, null, key_quit_text])
	super._on_open(args)


func _process(delta: float) -> void:
	_frame.advance(delta)
	if cards != null:
		cards.advance(delta)


## Keys wait while the cards slide. Cancel plays the reference's decision
## sound, not the cancel one.
func _on_input(event: InputEvent) -> bool:
	if cards != null and cards.is_moving():
		return true
	if dialogue.is_action(event, "cancel") and not _busy:
		take_quietly()
		if services.audio != null:
			services.audio.play(&"confirm")
	return super._on_input(event)


## The pointer over the card at `place`, 0 the middle one: as the cards'
## `pointer_act()` says.
func _point_card(place: int) -> void:
	_pointer_on(place, false)


## A click on the card at `place`: as the cards' `pointer_act()` says.
func _click_card(place: int) -> void:
	_pointer_on(place, true)


func _pointer_on(place: int, clicked: bool) -> void:
	if cards.is_moving() or not _pointable(cards.index + place):
		return
	var act := _Cards.pointer_act(place, clicked)
	if act["step"] != 0:
		_move(act["step"])
		_play(&"cursor")
	if act["confirm"]:
		_play(&"confirm")
		_act()


## The cards' words.
func words() -> Dictionary:
	return {
		"title": card_title_text,
		"damaged": damaged_title_text,
		"new": new_game_choice,
		"badges": badges_text,
		"pokedex": pokedex_text,
		"time": time_text,
	}


func refresh() -> void:
	slots = _card_slots()
	cards.slots = slots
	cursor = clampi(cursor, 0, maxi(slots.size() - 1, 0))
	_show_cursor()


func _card_slots() -> Array[int]:
	return _Cards.card_slots(save)


func _move(step: int) -> void:
	if cards.move(step):
		cursor = cards.index


func _show_cursor() -> void:
	if cards == null:
		return
	cards.index = cursor
	cards.fill()
	_prepare_selected.call_deferred()


func _ask_new_game(_number: int) -> bool:
	return true


## A game plays at once; a damaged file starts a new game.
func _ask_action(number: int) -> StringName:
	return &"new_game" if save.summary(number).get("damaged", false) else &"continue"
