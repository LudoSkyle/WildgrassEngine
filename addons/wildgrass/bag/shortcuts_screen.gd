## The items registered on the four keys, from the top: up, left, down,
## right. A direction uses its key's item; cancel, or the action that opened
## it, closes. The engine's scene uses Godot's default theme; a game points
## `wildgrass/screens/shortcuts` to its own.
##
## `Wildgrass.menu.open_shortcuts()`, the `movement` config's `shortcuts`
## action on a map; arguments: `close_action`, the input action that closes
## it too; `bag`, `dialogue`, `texts`, `audio`, the services (the engine's).
class_name WgShortcutsScreen
extends WgScreen

const _Bag := preload("res://addons/wildgrass/bag/bag.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

@export_group("Nodes")
## The keys' rows: a child each, `Up`, `Left`, `Down`, `Right`, holding a
## `Label` `Key`, a `TextureRect` `Icon`, a `Label` `Name`, a `Label` `Count`.
@export var rows: NodePath = ^"Panel/Rows"

@export_group("Texts")
## Each key, as the bag screen's choices say them.
@export var up_text := "wg.bag.on_up"
@export var left_text := "wg.bag.on_left"
@export var down_text := "wg.bag.on_down"
@export var right_text := "wg.bag.on_right"
## The name of a key with no item.
@export var empty_text := "wg.bag.no_item"

var bag: _Bag
var dialogue: _Dialogue
var texts: _Texts
var audio: WgAudioService
## The input action that closes the screen too; empty: cancel only.
var close_action := ""

var _busy := false


func _on_open(args: Dictionary) -> void:
	bag = services.bag
	dialogue = services.dialogue
	texts = services.texts
	if bag == null or dialogue == null or texts == null:
		push_error("shortcuts screen: no bag, dialogue or texts service")
		close()
		return
	audio = services.audio
	close_action = str(args.get("close_action", ""))
	bag.changed.connect(_on_bag_changed)
	bag.registered_changed.connect(refresh)
	var box := get_node_or_null(rows)
	for key in _Bag.KEYS:
		var row := box.get_node_or_null(String(key).capitalize()) if box != null else null
		if row is Control:
			_Pointer.listen(row, _no_point, click_on.bind(key))
	refresh()


func _on_close() -> void:
	if bag != null and bag.changed.is_connected(_on_bag_changed):
		bag.changed.disconnect(_on_bag_changed)
		bag.registered_changed.disconnect(refresh)


## A key held does not use its item again and again.
func _repeats(_key: String) -> bool:
	return false


func _on_input(event: InputEvent) -> bool:
	if _busy:
		return true
	if (
		dialogue.is_action(event, "cancel")
		or (
			not close_action.is_empty()
			and InputMap.has_action(close_action)
			and event.is_action_pressed(close_action)
		)
	):
		close()
		return true
	# The wheel's up and down are no shortcut (feature 45).
	if event.has_meta(&"pointer"):
		return false
	for key in _Bag.KEYS:
		if dialogue.is_action(event, key):
			_use(key)
			return true
	return false


## A click on key `key`'s row: its item used, as the key (feature 45).
func click_on(key: StringName) -> void:
	if not _busy and not is_closed():
		_use(key)


## Shows each key's item again: called whenever the bag changes.
func refresh() -> void:
	var box := get_node_or_null(rows)
	if box == null:
		return
	var labels := {&"up": up_text, &"left": left_text, &"down": down_text, &"right": right_text}
	for key in _Bag.KEYS:
		var row := box.get_node_or_null(String(key).capitalize())
		if row == null:
			continue
		var id := bag.on_key(key)
		var item := bag.item(id) if not id.is_empty() else null
		var key_label := row.get_node_or_null(^"Key") as Label
		if key_label != null:
			key_label.text = texts.label(labels[key])
		var icon := row.get_node_or_null(^"Icon") as TextureRect
		if icon != null:
			icon.texture = item.icon if item != null else null
		var name_label := row.get_node_or_null(^"Name") as Label
		if name_label != null:
			name_label.text = texts.label(item.name if item != null else empty_text)
		var count := row.get_node_or_null(^"Count") as Label
		if count != null:
			count.text = (
				"×%d" % bag.count(id) if item != null and (item.consumed or item.stacks) else ""
			)


## Uses the item on `key`, as the bag's Use; refused with the `buzzer`
## sound. Used, the screen closes.
func _use(key: StringName) -> void:
	var id := bag.on_key(key)
	if id.is_empty() or not bag.can_use(id):
		# The buzzer alone, as the reference: the key without its sound.
		take_quietly()
		if audio != null:
			audio.play(&"buzzer")
		return
	_busy = true
	var used: bool = await bag.use(id)
	_busy = false
	if used:
		close()


func _on_bag_changed(_id: StringName, _count: int) -> void:
	refresh()


func _takes_pointer_keys() -> bool:
	return true


## No cursor: the pointer over a row does nothing.
func _no_point() -> void:
	pass
