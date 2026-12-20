## The trainer card (feature 35): who the player is, since when, how long
## they have played, their money and their badges. The engine's scene is
## plain Godot controls, no picture of its own: its badges' pictures are
## the `badge_pictures` a game sets in it, the player's the look's `card`
## picture (`WgPlayerLook`). Written as it opens; cancel closes it. A game
## points `wildgrass/screens/trainer_card` to its own, and a look draws the
## card through `_show()`.
##
## `Wildgrass.screens.open(&"trainer_card")`, or the pause menu's entry.
class_name WgTrainerCardScreen
extends WgScreen

## Each badge's slot on the engine's scene.
const BADGE_SLOT := Vector2(32, 32)

@export_group("Nodes")
## The `Label`s of the name, the id, the money, the badges, the play time
## and the start date.
@export var name_label: NodePath = ^"Box/Name"
@export var id_label: NodePath = ^"Box/Id"
@export var money_label: NodePath = ^"Box/Money"
@export var badges_label: NodePath = ^"Box/Badges"
@export var time_label: NodePath = ^"Box/Time"
@export var started_label: NodePath = ^"Box/Started"
## The `TextureRect` of the player's picture.
@export var picture: NodePath = ^"Picture"
## The `Container` given a `TextureRect` per badge of the `trainer` config.
@export var badge_row: NodePath = ^"BadgeRow"

@export_group("Pictures")
## Each badge's picture, by id; a badge without one shows an empty slot.
@export var badge_pictures: Dictionary[StringName, Texture2D] = {}

@export_group("Texts")
@export var id_text := "wg.card.id"
@export var money_text := "wg.card.money"
@export var badges_text := "wg.card.badges"
@export var time_text := "wg.card.time"
@export var started_text := "wg.card.started"

var trainer: WgTrainerService
var texts: WgTextsService


func _on_open(_args: Dictionary) -> void:
	trainer = services.trainer
	texts = services.texts
	_show()


## The right button closes it, as cancel (feature 45).
func _takes_pointer_keys() -> bool:
	return true


func _on_input(event: InputEvent) -> bool:
	if services.dialogue.is_action(event, "cancel"):
		close()
		return true
	return false


## What the card shows now: `name`, `id` (the five digits shown), `money`,
## `badges` (how many), `won` (each badge of the config: won or not),
## `seconds` (the play time), `started` (`{day, month, year}`, empty when
## the game has no start date), `picture` (the look's `card` one, or null).
func card() -> Dictionary:
	var won := {}
	for id: String in trainer.config().badges:
		won[StringName(id)] = trainer.has_badge(StringName(id))
	var looks := services.player_look
	return {
		"name": trainer.name,
		"id": trainer.shown_id(),
		"money": int(services.bag.money) if services.bag != null else 0,
		"badges": trainer.badge_count(),
		"won": won,
		"seconds": int(services.clock.seconds) if services.clock != null else 0,
		"started": trainer.started_date(),
		"picture": looks.card_picture() if looks != null else null,
	}


## Writes the card; a look overrides it.
func _show() -> void:
	var shown := card()
	_write(name_label, str(shown["name"]))
	_write(id_label, texts.label(id_text, {"id": "%05d" % int(shown["id"])}))
	_write(money_label, texts.label(money_text, {"money": shown["money"]}))
	_write(badges_label, texts.label(badges_text, {"badges": shown["badges"]}))
	var seconds := int(shown["seconds"])
	_write(
		time_label,
		texts.label(time_text, {"time": "%d:%02d" % [seconds / 3600, (seconds / 60) % 60]})
	)
	var started: Dictionary = shown["started"]
	_write(started_label, texts.label(started_text, started) if not started.is_empty() else "")
	var drawn := get_node_or_null(picture) as TextureRect
	if drawn != null:
		drawn.texture = shown["picture"]
	var row := get_node_or_null(badge_row) as Container
	if row == null:
		return
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
	var won: Dictionary = shown["won"]
	for id: StringName in won:
		var slot := TextureRect.new()
		slot.name = String(id)
		slot.custom_minimum_size = BADGE_SLOT
		slot.texture = badge_pictures.get(id) if won[id] else null
		row.add_child(slot)


func _write(path: NodePath, text: String) -> void:
	var written := get_node_or_null(path) as Label
	if written != null:
		written.text = text
		written.visible = not text.is_empty()
