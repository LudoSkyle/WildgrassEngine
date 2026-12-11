## Studio's save screen (feature 27, step 8): the engine's save screen
## (`WgSaveScreen`, feature 9) drawn as the reference draws it, on 320 ×
## 240: the drifting background, the header `load/frame_save`, the row of
## save cards (`studio_save_cards.gd`) the files show, the game's file in
## the middle; left and right move along it when the game may be written
## in any file (else the buzzer). Confirm writes the game there, asking
## nothing and saying nothing but a failure; cancel closes.
class_name WgStudioSaveScreen
extends WgSaveScreen

signal _picked(slot: int)

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Cards := preload("res://addons/wildgrass/studio/look/studio_save_cards.gd")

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

var look: WgStudioLookConfig
var cards: _Cards

var _frame: _Frame
var _choosing := false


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
	_frame.add_keys(self, [key_save_text, null, null, key_quit_text])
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


func _on_input(event: InputEvent) -> bool:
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


## The file chosen on the cards, 0 if cancelled.
func _choose_file(_current: int) -> int:
	_choosing = true
	return await _picked


func _choose(slot: int) -> void:
	_choosing = false
	_picked.emit(slot)
