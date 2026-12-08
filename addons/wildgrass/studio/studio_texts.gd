## Studio's text files (`Data/Text/Dialogs/<file>.csv`), read as data in the
## current language: a line, a whole file, `{text:file:line}` in any text, and
## Studio's `[VAR …]` tokens.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _DialogFiles := preload("res://addons/wildgrass/studio/studio_dialog_files.gd")

## The text files, inside the data folder.
const FOLDER := _DialogFiles.FOLDER

static var _token := RegEx.create_from_string("\\[VAR (\\w+)(?:\\(([^)]*)\\))?\\]")

@warning_ignore("shadowed_global_identifier") var log: _Log
## Gives the language read now; set by the Studio layer to the engine
## texts' `reading_language`.
var language_of := Callable()

var _paths: _Paths
var _config: _ConfigRegistry
var _dialogs := _DialogFiles.new()
var _warned: Dictionary[String, bool] = {}


## Declares the `studio` config in `config_registry` if it was not.
func _init(paths: _Paths, logger: _Log, config_registry: _ConfigRegistry) -> void:
	_paths = paths
	log = logger
	_config = config_registry
	if not _config.is_registered(&"studio"):
		_config.register(&"studio", WgStudioConfig, "studio")


## Line `line` of file `file`, in the current language, else the fallback
## locale's, else the first cell with a text; `\nl` is a line break. Empty,
## logged once, if missing.
func line(file: int, at: int) -> String:
	return _line(file, at, true)


## Every line of file `file`, in the current language.
func file_lines(file: int) -> PackedStringArray:
	var data := _file(file, true)
	var lines := PackedStringArray()
	if data.is_empty():
		return lines
	for at in (data["rows"] as Array).size():
		lines.append(_DialogFiles.pick(data, at, _language(), _columns()))
	return lines


## Every cell of a line, by its column's language code; {} if missing.
func cells(file: int, at: int) -> Dictionary:
	var data := _file(file, false)
	if not _DialogFiles.has_line(data, at):
		return {}
	var found := {}
	var row: PackedStringArray = data["rows"][at]
	var header: PackedStringArray = data["header"]
	for index in mini(header.size(), row.size()):
		if not _DialogFiles.is_empty(row[index]):
			found[header[index]] = row[index].replace("\\nl", "\n")
	return found


## True if line `at` of file `file` says something in some language.
func says(file: int, at: int) -> bool:
	return not cells(file, at).is_empty()


## True if `{text:file:line}` has a cell of its own in language `code`, not
## the fallback's.
func text_given(argument: String, code: String) -> bool:
	var parts := argument.split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return false
	var data := _file(parts[0].to_int(), false)
	var at := parts[1].to_int()
	if not _DialogFiles.has_line(data, at):
		return false
	var row: PackedStringArray = data["rows"][at]
	var index := _DialogFiles.column(data["header"], code, _columns())
	return index >= 0 and index < row.size() and not _DialogFiles.is_empty(row[index])


## `{text:file:line}`: the placeholder texts gain.
func text_reference(argument: String) -> Variant:
	var parts := argument.split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		_warn_once("bad Studio text reference {text:%s}" % argument)
		return "{text:%s}" % argument
	return line(parts[0].to_int(), parts[1].to_int())


## Studio's `[VAR NAME(000n, …)]` reads the value `name_n`, `[VAR NAME]`
## the value `name`, as placeholders; a token of digits alone (a format code)
## shows nothing.
func tokens(text: String) -> String:
	var result := ""
	var from := 0
	for found: RegExMatch in _token.search_all(text):
		var value_name := found.get_string(1).to_lower()
		var index := found.get_string(2).get_slice(",", 0).strip_edges()
		var format_code := value_name.is_valid_int()
		if index.is_valid_hex_number():
			value_name += "_%d" % index.hex_to_int()
		result += (
			text.substr(from, found.get_start() - from)
			+ ("" if format_code else "{%s}" % value_name)
		)
		from = found.get_end()
	return result + text.substr(from)


func _line(file: int, at: int, report: bool) -> String:
	var data := _file(file, report)
	if data.is_empty():
		return ""
	if not _DialogFiles.has_line(data, at):
		if report:
			_warn_once("no line %d in Studio text file %d" % [at, file])
		return ""
	return _DialogFiles.pick(data, at, _language(), _columns())


func _file(file: int, report: bool) -> Dictionary:
	var path := _paths.resolve(&"data", FOLDER + "%d.csv" % file)
	var data := _dialogs.read(path)
	if report and data.is_empty():
		_warn_once("no Studio text file %s" % path)
	return data


## The `studio` config's `columns`: a Godot locale's column in the files.
func _columns() -> Dictionary:
	return (_config.get_config(&"studio") as WgStudioConfig).columns


## The language read: the engine texts' (`label_in()` reading another), else
## the one shown.
func _language() -> String:
	return language_of.call() if language_of.is_valid() else TranslationServer.get_locale()


func _warn_once(message: String) -> void:
	if _warned.has(message):
		return
	_warned[message] = true
	log.warn(&"studio", message)
