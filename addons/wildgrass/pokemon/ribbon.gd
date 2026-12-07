## A ribbon a Pokémon may wear (feature 26): what it is called, why it was
## given, the title it gives. Its texts are labels, shown through
## `Wildgrass.texts.label()`.
class_name WgRibbon
extends Resource

@export var id: StringName = &""
## Its number, which its texts follow.
@export var number := 0
@export var name := ""
@export_multiline var description := ""
## What a Pokémon wearing it as its title is called after its name ("the
## Champion"); empty: it gives none.
@export var title := ""
## Its picture, read the first time it shows: an imported ribbon names its
## file, not loaded until shown.
@export var picture: Texture2D:
	get:
		if picture == null and not picture_path.is_empty():
			picture = _load_picture()
		return picture
@export var picture_path := ""


## A ribbon naming its picture's file saves the name, not the picture.
func _validate_property(property: Dictionary) -> void:
	if property["name"] == "picture" and not picture_path.is_empty():
		property["usage"] = int(property["usage"]) & ~PROPERTY_USAGE_STORAGE


func gives_title() -> bool:
	return not title.is_empty()


func _load_picture() -> Texture2D:
	var found: Texture2D = null
	if ResourceLoader.exists(picture_path):
		found = load(picture_path) as Texture2D
	elif FileAccess.file_exists(picture_path):
		var image := Image.load_from_file(picture_path)
		if image != null:
			found = ImageTexture.create_from_image(image)
	if found == null:
		push_warning("ribbon '%s': no picture at %s" % [id, picture_path])
		picture_path = ""
	return found
