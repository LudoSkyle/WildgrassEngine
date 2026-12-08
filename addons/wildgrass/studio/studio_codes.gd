## Studio's text codes, converted one way wherever a Studio text is shown:
## the game's texts (`text_tokens`), the engine's labels said with Studio's
## words, and the import of Studio's events. `[VAR NAME(000n)]` is the value
## `name_n`, a plural or gender branch the engine's choice, `[WAIT n]` (frames)
## the engine's pause.
extends RefCounted

## The flag Studio reads as the player's gender (switch 1: a girl).
const GIRL := "switch_1"
## `[VAR NAME]` or `[VAR NAME(arguments)]`.
const CODE := "\\[VAR (\\w+)(?:\\(([^)]*)\\))?\\]"
## Studio's plural branch, `[VAR NUMBRNCH(000n,PPSS)]` then the forms: its
## first `SS` letters said for one, the next `PP` for more, then the rest.
const PLURAL_BRANCH := "\\[VAR NUMBRNCH\\(([0-9A-Fa-f]{4}),([0-9A-Fa-f]{4})\\)\\]([^\\[]*)"
## Studio's gender branch, `[VAR GENDBR(00FF,GGBB)]` then the forms: its
## first `BB` letters for a boy, the next `GG` for a girl, then the rest.
const GENDER_BRANCH := "\\[VAR GENDBR\\([0-9A-Fa-f]{4},([0-9A-Fa-f]{4})\\)\\]([^\\[]*)"
## An item's plural mark and the item's colour, never set by the reference:
## nothing shown, as there.
const SILENT := "(?i)\\[VAR (?:ITEMPLUR[0-9]|ICOLOR[0-9]*(?:\\([^)]*\\))?)\\]"
## Studio's pause in frames, `[WAIT 20]`.
const WAIT := "\\[WAIT ([0-9]+)\\]"

static var _code := RegEx.create_from_string(CODE)
static var _plural_branch := RegEx.create_from_string(PLURAL_BRANCH)
static var _gender_branch := RegEx.create_from_string(GENDER_BRANCH)
static var _silent := RegEx.create_from_string(SILENT)
static var _wait := RegEx.create_from_string(WAIT)


## Every code of `text` the engine's way: branches, the silent codes, the
## values (`{name_n}`) and the pauses. What the game shows and what the
## import writes.
static func convert(text: String) -> String:
	return waits(values(genders(plurals(text))))


## Studio's plural branches, each as `fill` gives it: `fill(value, lengths,
## after)` (the value's code as written, `0001`; the forms' lengths; the text
## after the code) returns the text in its place, or null to leave the
## branch as written. By default `{plural_n?more|one}`, `plural_n` set by a
## script (`text.set_plural`).
static func plurals(text: String, fill := Callable()) -> String:
	return _replace(
		_plural_branch,
		text,
		func(found: RegExMatch) -> String:
			var value := found.get_string(1)
			var lengths := found.get_string(2).hex_to_int()
			var after := found.get_string(3)
			if not fill.is_valid():
				return plural("plural_%d" % value.hex_to_int(), lengths, after)
			var given: Variant = fill.call(value, lengths, after)
			return str(given) if given != null else found.get_string()
	)


## Studio's gender branches as the player's gender,
## `{flag:switch_1?girl|boy}`.
static func genders(text: String) -> String:
	return _replace(
		_gender_branch,
		text,
		func(found: RegExMatch) -> String:
			return gendered(found.get_string(1).hex_to_int(), found.get_string(2))
	)


## Every `[VAR …]` left as the value it reads, `{name_n}`; a format code (an
## article, a particle) and the silent codes show nothing.
static func values(text: String) -> String:
	text = _silent.sub(text, "", true)
	return _replace(
		_code,
		text,
		func(found: RegExMatch) -> String:
			var named := value_name(found.get_string(1), found.get_string(2))
			return "{%s}" % named if not named.is_empty() else ""
	)


## Every `[WAIT n]` as the engine's pause.
static func waits(text: String) -> String:
	return _replace(
		_wait, text, func(found: RegExMatch) -> String: return pause(found.get_string(1).to_int())
	)


## The value code `code` reads with `arguments`: `PKNICK`, `0001` is
## `pknick_1`, `TRNAME` alone `trname`; empty for a code of digits alone (a
## format code).
static func value_name(code: String, arguments := "") -> String:
	var named := code.to_lower()
	if named.is_valid_int():
		return ""
	var index := arguments.get_slice(",", 0).strip_edges()
	if index.is_valid_hex_number():
		named += "_%d" % index.hex_to_int()
	return named


## A plural branch as the engine's choice on the value `choice`: `lengths`,
## the plural's letters times 256 and the singular's, `after`, the forms then
## the rest.
static func plural(choice: String, lengths: int, after: String) -> String:
	var one := after.substr(0, lengths & 0xFF)
	var more := after.substr(lengths & 0xFF, lengths >> 8)
	return "{%s?%s|%s}%s" % [choice, more, one, after.substr((lengths & 0xFF) + (lengths >> 8))]


## A plural branch said for one, always.
static func singular(lengths: int, after: String) -> String:
	return after.substr(0, lengths & 0xFF) + after.substr((lengths & 0xFF) + (lengths >> 8))


## A gender branch as the player's gender: `lengths`, the girl's letters
## times 256 and the boy's, `after`, the forms then the rest.
static func gendered(lengths: int, after: String) -> String:
	var boy := after.substr(0, lengths & 0xFF)
	var girl := after.substr(lengths & 0xFF, lengths >> 8)
	return "{flag:%s?%s|%s}%s" % [GIRL, girl, boy, after.substr((lengths & 0xFF) + (lengths >> 8))]


## Studio's pause of `frames` (60 a second) as the engine's tag.
static func pause(frames: int) -> String:
	return "[pause=%s]" % String.num(frames / 60.0, 3)


static func _replace(pattern: RegEx, text: String, fill: Callable) -> String:
	var result := ""
	var from := 0
	for found: RegExMatch in pattern.search_all(text):
		result += text.substr(from, found.get_start() - from) + str(fill.call(found))
		from = found.get_end()
	return result + text.substr(from)
