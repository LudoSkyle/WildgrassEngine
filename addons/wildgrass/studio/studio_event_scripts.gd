## Studio's scripts in its events (feature 22): the Ruby they run, the
## GDScript the project writes for each by hand, the texts and text
## variables those scripts say, and Studio's battle scripts. The events'
## reader (`studio_events.gd`) extends it. The Studio layer's.
extends RefCounted

const _StudioMessages := preload("res://addons/wildgrass/studio/studio_messages.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")
const _StudioReceiving := preload("res://addons/wildgrass/studio/studio_receiving.gd")

static var _module := RegEx.create_from_string("(?<![\\w:])(?:::)?[A-Z]\\w*::")

## Problems met: a map file unread.
var problems: Array[String] = []
## The Studio project's `Data` folder.
var data_folder := ""
## The words of messages and choices.
var messages: _StudioMessages
## The project's own GDScript for Studio's Ruby scripts (feature 22),
## written by hand: one `<hash>.gd` each; those still to write in
## `to_translate/`. Empty: none read, none written.
var scripts_folder := ""
## The scripts not written yet, by their hash: their files to write.
var to_translate: Dictionary[String, bool] = {}

## A script's `ext_text(file, line)`.
var _ext_text := RegEx.create_from_string("ext_text\\((\\d+), *(\\d+)\\)")
## A script's text naming a line of Studio's files: `"19, 168 …"`.
var _text_reference := RegEx.create_from_string('"([0-9]+),( |)([0-9]+)')
## A script saying Studio's item messages.
var _item_words := RegEx.create_from_string("(^|[^.\\w])(pick_item|give_item|add_item)\\(")
## A script giving a Pokémon as the reference's sequence does.
var _received_words := RegEx.create_from_string("(^|[^.\\w])receive_pokemon_sequence\\(")
## A script setting a text variable: `set_variable('[PLAYER]', …)`.
var _set_variable := RegEx.create_from_string("set_variable\\(\\s*[\"'](\\[[A-Za-z0-9_]+\\])[\"']")
## A battle script of Studio's: `00003 PalbolskyBattle.rb`.
var _battle_file := RegEx.create_from_string("^([0-9]+) .*\\.rb$")

var _script_method := RegEx.create_from_string(
	"^\\s*(?:[A-Za-z_][\\w]*::)*(?:[$@]?[A-Za-z_]\\w*(?:\\([^()]*\\))?\\.)*([A-Za-z_]\\w*[?!]?)"
)


## The code of a command of Studio's list; 0 for anything else.
static func code_of(command: Variant) -> int:
	return int((command as Dictionary).get("code", 0)) if command is Dictionary else 0


## The parameters of a command of Studio's list; `missing` without any.
static func parameters_of(command: Variant, missing: Array = []) -> Array:
	var found: Variant = (
		(command as Dictionary).get("parameters", missing) if command is Dictionary else missing
	)
	return found if found is Array else missing


## The text variables (`[POKE]`) scripts set in `lists`, for messages to read.
func gather_text_variables(lists: Array) -> void:
	for list: Variant in lists:
		for command: Variant in list if list is Array else []:
			if command is Dictionary and code_of(command) in [355, 655]:
				_gather_text_variables_of(str(parameters_of(command, [""])[0]))


## The text variables (`[PLAYER]`) Ruby `ruby` sets, for messages to read.
func _gather_text_variables_of(ruby: String) -> void:
	for found: RegExMatch in _set_variable.search_all(ruby):
		if not found.get_string(1) in messages.text_variables:
			messages.text_variables.append(found.get_string(1))


## The GDScript of Studio's Ruby `ruby`, a condition's (`condition`) or
## a script's lines: the body the project wrote by hand; "" if it has
## none, its file to write made. A file the project wrote whose function
## cannot be taken is a problem, and no file to write is made beside it.
## The engine translates no Ruby.
func translated(ruby: String, condition: bool) -> String:
	var name := hash_of(ruby)
	var own := scripts_folder.path_join(name + ".gd")
	if not scripts_folder.is_empty() and FileAccess.file_exists(own):
		var body := body_of(FileAccess.get_file_as_string(own), condition)
		if not body.is_empty():
			_keep_texts_of(body)
			return body
		problems.append(
			(
				"%s: no %s to take"
				% [own, "check() returning one expression" if condition else "run()"]
			)
		)
		return ""
	_write_to_translate(name, ruby, condition)
	return ""


## Where the project writes the GDScript of `ruby`, for a message: its own
## file if it wrote one, else its file to write; its hash with no scripts
## folder.
func to_write(ruby: String) -> String:
	var name := hash_of(ruby) + ".gd"
	if scripts_folder.is_empty():
		return name
	var own := scripts_folder.path_join(name)
	return (
		own
		if FileAccess.file_exists(own)
		else scripts_folder.path_join("to_translate").path_join(name)
	)


## `ruby` as a file to write quotes it: each module's name, the first of a
## chain (`Mod::Var::TMP5`, `::Mod::Text`), as `<module>`.
static func masked(ruby: String) -> String:
	return _module.sub(ruby, "<module>::", true)


## Gives each `ext_text(file, line)` of `script`, and each of its texts
## naming a line of Studio's files (`"19, 168 …"`), its key in the messages'
## words; the item messages to a script giving items.
func _keep_texts_of(script: String) -> void:
	if _item_words.search(script) != null:
		messages.item_keys()
	if _received_words.search(script) != null:
		for at in range(_StudioReceiving.RECEIVED, _StudioReceiving.STORED + 1):
			messages.text_key(_StudioReceiving.FILE, at)
	for found in _ext_text.search_all(script):
		messages.text_key(found.get_string(1).to_int(), found.get_string(2).to_int())
	for found in _text_reference.search_all(script):
		messages.text_key(found.get_string(1).to_int(), found.get_string(3).to_int())


## The name of the translation of `ruby`: the first 12 hex of its SHA-1.
static func hash_of(ruby: String) -> String:
	return ruby.sha1_text().substr(0, 12)


## The body of `func run()` (or, `condition`, the expression `func check()`
## returns) in a translation's text; "" if it has none.
static func body_of(text: String, condition: bool) -> String:
	var lines := text.split("\n")
	var start := -1
	for index in lines.size():
		if lines[index].begins_with("func check(" if condition else "func run("):
			start = index + 1
			break
	if start < 0:
		return ""
	var body: Array[String] = []
	for index in range(start, lines.size()):
		var line := lines[index]
		if not line.is_empty() and not line.begins_with("\t"):
			break
		body.append(line.trim_prefix("\t"))
	while not body.is_empty() and body[-1].strip_edges().is_empty():
		body.pop_back()
	var joined := "\n".join(body)
	if condition:
		return joined.trim_prefix("return ").strip_edges() if joined.begins_with("return ") else ""
	return joined


## True if nobody wrote in the file to write `text`: its function still
## `pass` or `return false`. Such a file is written again at each import.
static func untouched(text: String) -> bool:
	return body_of(text, false) == "pass" or body_of(text, true) == "false"


func _write_to_translate(name: String, ruby: String, condition: bool) -> void:
	to_translate[name] = true
	if scripts_folder.is_empty():
		return
	var folder := scripts_folder.path_join("to_translate")
	var path := folder.path_join(name + ".gd")
	if FileAccess.file_exists(path) and not untouched(FileAccess.get_file_as_string(path)):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var text := (
		(
			'extends "%s"\n# Studio\'s script, in Ruby, to write in '
			+ "GDScript below with Studio's\n# words; then move this file "
			+ "up a folder.\n#\n"
		)
		% _Studio.SCRIPT_CONTEXT
	)
	for line in masked(ruby).split("\n"):
		text += ("#   " + line).strip_edges(false, true) + "\n"
	text += (
		"\n\nfunc check():\n\treturn false\n" if condition else "\n\nfunc run() -> void:\n\tpass\n"
	)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)


## Studio's battle scripts (`Data/Events/Battle/<number> <name>.rb`,
## feature 33 step 11) for the game to write in `folder`: one written
## (`00003.gd`) keeps the lines of Studio's files it says; one not written
## gets its file to write, `to_translate/00003.gd`, its Ruby quoted, its
## comments dropped (written again at each import until a `func` is
## written in it). Returns how many are still to write.
func write_battle_scripts(folder: String) -> int:
	var studio := data_folder.path_join("Events/Battle")
	if folder.is_empty() or not DirAccess.dir_exists_absolute(studio):
		return 0
	var count := 0
	for file in DirAccess.get_files_at(studio):
		var found := _battle_file.search(file)
		if found == null:
			continue
		var ruby := FileAccess.get_file_as_string(studio.path_join(file))
		_gather_text_variables_of(ruby)
		var name := "%05d.gd" % found.get_string(1).to_int()
		var own := folder.path_join(name)
		if FileAccess.file_exists(own):
			_keep_texts_of(FileAccess.get_file_as_string(own))
			continue
		count += 1
		_write_battle_script(folder.path_join("to_translate"), name, file.get_basename(), ruby)
	return count


func _write_battle_script(folder: String, name: String, title: String, ruby: String) -> void:
	var path := folder.path_join(name)
	if FileAccess.file_exists(path) and "\nfunc " in FileAccess.get_file_as_string(path):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var text := (
		(
			'extends "%s"\n# Studio\'s battle script %s, in Ruby, to write in '
			+ "GDScript below with\n# Studio's words at the battle's moments; then "
			+ "move this file up a folder.\n#\n"
		)
		% [_Studio.BATTLE_SCRIPT, title]
	)
	for line in masked(ruby).split("\n"):
		if not line.strip_edges().begins_with("#"):
			text += ("#   " + line).strip_edges(false, true) + "\n"
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)


## The method a Studio script line calls, its receiver and modules dropped:
## `ge(2).animate_from_charset([0,1],20)` is `animate_from_charset`.
func script_method(line: String) -> String:
	var found := _script_method.search(line)
	return found.get_string(1) if found != null else ""
