## The people of Studio's variable 18 in the followers' line: the project's
## actors from the second on, each showing its character sheet, as the
## reference's. Read from `Data/Actors.rxdata` in a Studio project, from
## what the import kept (`FILE`) in a game made of one; the sheet a Change
## Actor Graphic gave an actor (kept in the story) comes first. The Studio
## layer's; nothing of the engine depends on it.
extends RefCounted

const _Reader := preload("res://addons/wildgrass/studio/marshal_reader.gd")

## The actors' sheets as the import keeps them: `{"2": "sheet"}`.
const FILE := "res://studio/actors.json"
## The story value keeping the sheet given to an actor, by its number.
const SHEET := "studio_actor_%d_sheet"
## The one keeping its name once an event changes it.
const NAME := "studio_actor_%d_name"

## Where the actors the import kept are.
var file := FILE

var _followers: WeakRef
var _story: WeakRef
var _paths: WgPathsService
## Each one in the line, by its actor's number. Untyped: one freed with the
## line stays until the next `follow()`.
var _people := {}
## The actors' sheets, read once.
var _sheets: Dictionary[int, String] = {}
var _read := false


## An actor in the line, as Studio's scripts read it too
## (`follow_me.human_entities()`).
class Person:
	extends WgFollower
	## Its actor's number.
	var actor := 0
	## The name of the sheet it shows.
	var character_name := ""


func _init(followers: WgFollowersService, story: WgStoryService, paths: WgPathsService) -> void:
	_followers = weakref(followers)
	_story = weakref(story)
	_paths = paths


## The first `count` actors from the second on follow; those the project
## has not are passed over.
func follow(count: int) -> void:
	var followers: WgFollowersService = _followers.get_ref()
	if followers == null:
		return
	var wanted := numbers(count)
	for number: int in _people.keys():
		var person: Variant = _people[number]
		if is_instance_valid(person) and number in wanted:
			continue
		_people.erase(number)
		if is_instance_valid(person):
			followers.remove(person)
			(person as Node).free()
	for number in wanted:
		if not _people.has(number):
			_people[number] = _made(number)
			followers.add(_people[number])


## The numbers of the first `count` actors from the second on the project
## has.
func numbers(count: int) -> Array[int]:
	var found: Array[int] = []
	if count <= 0:
		return found
	_read_sheets()
	for number in range(2, 2 + mini(count, _sheets.size())):
		if _sheets.has(number):
			found.append(number)
	return found


## The name of actor `number`'s character sheet: the one an event gave it,
## else its own; "" if none.
func sheet_of(number: int) -> String:
	_read_sheets()
	var story: WgStoryService = _story.get_ref()
	var given := StringName(SHEET % number)
	if story != null and story.has_value(given):
		return str(story.value(given))
	return _sheets.get(number, "")


## Shows each one's sheet again: an event gave one of them another.
func refresh() -> void:
	for number: int in _people:
		if is_instance_valid(_people[number]):
			_dress(_people[number])


## The sheet each actor of `data_folder`'s `Actors.rxdata` shows, by its
## number.
static func sheets_in(data_folder: String) -> Dictionary[int, String]:
	return _field_in(data_folder, "character_name")


## The name of each actor of `data_folder`'s `Actors.rxdata`, by its number.
static func names_in(data_folder: String) -> Dictionary[int, String]:
	return _field_in(data_folder, "name")


static func _field_in(data_folder: String, field: String) -> Dictionary[int, String]:
	var found: Dictionary[int, String] = {}
	var path := data_folder.path_join("Actors.rxdata")
	var listed: Variant = _Reader.new().read_file(path) if FileAccess.file_exists(path) else null
	for actor: Variant in listed if listed is Array else []:
		if actor is Dictionary:
			var fields: Dictionary = actor
			found[int(fields.get("id", 0))] = str(fields.get(field, ""))
	return found


## Keeps the actors of `data_folder` in `path` for the game made of the
## project. Returns `path`, or "" without actors.
static func write(data_folder: String, path := FILE) -> String:
	var sheets := sheets_in(data_folder)
	if sheets.is_empty():
		return ""
	var kept := {}
	for number in sheets:
		kept[str(number)] = sheets[number]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var written := FileAccess.open(path, FileAccess.WRITE)
	if written == null:
		return ""
	written.store_string(JSON.stringify(kept, "\t") + "\n")
	return path


func _read_sheets() -> void:
	if _read:
		return
	_read = true
	_sheets = sheets_in(_paths.root(&"data"))
	if not _sheets.is_empty() or not FileAccess.file_exists(file):
		return
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	for number: Variant in kept if kept is Dictionary else {}:
		_sheets[int(str(number))] = str(kept[number])


func _made(number: int) -> Person:
	var person := Person.new()
	person.actor = number
	person.name = "Actor%d" % number
	# Variable 18, saved, brings it back.
	person.saved = false
	var drawn := WgCharacterSprite.new()
	drawn.name = "Sprite"
	person.add_child(drawn)
	_dress(person)
	return person


func _dress(person: Person) -> void:
	var sheet := sheet_of(person.actor)
	person.character_name = sheet
	(person.get_node(^"Sprite") as WgCharacterSprite).sheet = (
		_paths.texture(_paths.resolve(&"graphics", "characters/%s.png" % sheet))
		if not sheet.is_empty()
		else null
	)
