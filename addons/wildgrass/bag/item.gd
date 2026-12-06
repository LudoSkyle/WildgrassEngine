## An item: what it is called, where it goes in the bag, what it costs, how it
## is used. Its texts may hold placeholders, shown through
## `Wildgrass.texts.format()`.
class_name WgItem
extends Resource

@export var id: StringName = &""
## Items that work alike share one: `heal`, `repel`…
@export var kind: StringName = &""
@export var name := ""
@export_multiline var description := ""
@export var plural := ""
## The id of its pocket.
@export var pocket: StringName = &""
## Its place when a pocket is sorted.
@export var position := 0
@export var price := 0
@export var icon: Texture2D:
	get:
		if icon == null and not icon_path.is_empty():
			icon = _load_icon()
		return icon
## Used up when used; one that is not is kept once (unless it `stacks`),
## never tossed, shown without a count.
@export var consumed := true
## Kept as many times as given, though not consumed (Studio's items: their
## only limit is the bag's).
@export var stacks := false
## Usable outside battle.
@export var usable := false
## Shown by the bag in a battle (feature 33): its kind's battle use, if it
## has one, says what it does.
@export var battle_usable := false
## A Pokémon may hold it (given on the party screen, feature 25).
@export var holdable := false
## What its kind adds: hp to heal, a catch rate…
@export var data: Dictionary = {}
## Where its icon is, loaded the first time it shows: an imported item
## names its picture, not loaded until shown.
@export var icon_path := ""
## Called with the path of an icon that is missing.
var on_missing_icon := Callable()


## An item naming its icon's file saves the name, not the picture: saving
## it never loads the icon.
func _validate_property(property: Dictionary) -> void:
	if property["name"] == "icon" and not icon_path.is_empty():
		property["usage"] = int(property["usage"]) & ~PROPERTY_USAGE_STORAGE


## Its name for `count` of it: the plural when more than one, if it has one.
func name_for(count: int) -> String:
	return plural if count > 1 and not plural.is_empty() else name


func _load_icon() -> Texture2D:
	if ResourceLoader.exists(icon_path):
		return load(icon_path) as Texture2D
	if FileAccess.file_exists(icon_path):
		var image := Image.load_from_file(icon_path)
		if image != null:
			return ImageTexture.create_from_image(image)
	if on_missing_icon.is_valid():
		on_missing_icon.call(icon_path)
	icon_path = ""
	return null
