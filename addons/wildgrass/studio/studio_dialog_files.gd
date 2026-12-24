## Studio's dialog files (`Data/Text/Dialogs/<file>.csv`), read one way for
## the game and for the import of Studio's events: the same line number names
## the same words in both. A header of language codes (an `index` column
## first is not one), then one line per text, an empty line kept.
extends RefCounted

## The dialog files, inside the data folder.
const FOLDER := "Text/Dialogs/"

## What Studio writes in a cell not translated: `[~ 0]`, `[~ 1]`…
static var _untranslated := RegEx.create_from_string("^\\[~ ?\\d+\\]$")
## The `\r` written in full after a word, a space before it with it.
static var _return_mark := RegEx.create_from_string(" ?\\\\r(?=\\s|$)")
## A kanji and its reading, `{相手|あいて}`; a reading is kana alone, which no
## placeholder nor branch is.
static var _reading := RegEx.create_from_string("\\{[^{}|?:]+\\|([\\x{3041}-\\x{30ff}]+)\\}")

## Path -> `{"header": its language codes, "rows": its lines}`; empty if missing.
var _files: Dictionary[String, Dictionary] = {}


## The file at `path`, read once: `{"header": PackedStringArray, "rows":
## Array[PackedStringArray]}`, or {} if there is none.
func read(path: String) -> Dictionary:
	if not _files.has(path):
		_files[path] = _read(path)
	return _files[path]


## Line `at` (one `has_line()` holds) of a file `read()` gave, in `locale`
## (its column found by `column()`), else the fallback locale's, else the
## first cell with a text, as `plain()` writes it. Empty if it has no text.
static func pick(data: Dictionary, at: int, locale: String, columns := {}) -> String:
	var header: PackedStringArray = data["header"]
	var row: PackedStringArray = data["rows"][at]
	var fallback := str(ProjectSettings.get_setting("internationalization/locale/fallback", "en"))
	for code: String in [locale, fallback]:
		var index := column(header, code, columns)
		if index >= 0 and index < row.size() and not is_empty(row[index]):
			return plain(row[index])
	for cell in row:
		if not is_empty(cell):
			return plain(cell)
	return ""


## A cell's text: `\nl` is a line break; the `\r` Studio's lines keep after a
## word shows nothing (STU-425); a kanji is said by its reading (STU-450).
static func plain(cell: String) -> String:
	if cell.contains("|"):
		cell = _reading.sub(cell, "$1", true)
	return _return_mark.sub(cell, "", true).replace("\\nl", "\n")


## The column of a Godot locale in `header`: mapped by `columns`
## (`{"ja": "kana"}`), or its own code, or its language alone
## (`fr_FR` -> `fr`); -1 if none.
static func column(header: PackedStringArray, locale: String, columns := {}) -> int:
	for code: String in [locale, locale.get_slice("_", 0)]:
		var index := header.find(str(columns.get(code, code)).to_lower())
		if index >= 0:
			return index
	return -1


## The Godot locale of a header's column: the one `columns` maps to it
## (`{"ja": "kana"}`), else its own code.
static func locale_of(column: String, columns := {}) -> String:
	for locale: String in columns:
		if str(columns[locale]).to_lower() == column:
			return locale
	return column


## True if line `at` is in a file `read()` gave.
static func has_line(data: Dictionary, at: int) -> bool:
	return at >= 0 and at < (data.get("rows", []) as Array).size()


## An empty cell, or one Studio left untranslated.
static func is_empty(cell: String) -> bool:
	return cell.is_empty() or _untranslated.search(cell) != null


static func _read(path: String) -> Dictionary:
	var csv := FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
	if csv == null:
		return {}
	var header := PackedStringArray()
	for code: String in csv.get_csv_line():
		header.append(code.strip_edges().to_lower())
	# Some files start with each line's index (8999): not a language.
	var indexed := not header.is_empty() and header[0] == "index"
	if indexed:
		header.remove_at(0)
	var rows: Array[PackedStringArray] = []
	while not csv.eof_reached():
		var row := csv.get_csv_line()
		if csv.eof_reached() and row.size() <= 1 and (row.is_empty() or row[0].is_empty()):
			break
		if indexed and not row.is_empty():
			row.remove_at(0)
		rows.append(row)
	return {"header": header, "rows": rows}
