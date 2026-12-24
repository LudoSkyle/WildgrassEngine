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
## The space French writes before its marks.
const NO_BREAK_SPACE := "\u00a0"
## Studio's French article codes, 1400 to 1408 (STU-106), as the engine's
## article forms (`{article:<form>:<value>}`, TXT-021): the even ones
## inside a sentence, the odd ones opening it; 1408, "de" alone, whatever
## the name's gender.
const ARTICLE_FORMS: Dictionary[String, String] = {
	"1400": "definite",
	"1401": "definite_capital",
	"1402": "indefinite",
	"1403": "indefinite_capital",
	"1404": "to_definite",
	"1405": "to_definite_capital",
	"1406": "of_definite",
	"1407": "of_definite_capital",
	"1408": "of",
}
## An article code, then the code of the value it is said before.
const ARTICLE_CODE := "\\[VAR (140[0-8])\\([^)]*\\)\\](?=\\[VAR ([^\\]]+)\\])"

static var _code := RegEx.create_from_string(CODE)
static var _plural_branch := RegEx.create_from_string(PLURAL_BRANCH)
static var _gender_branch := RegEx.create_from_string(GENDER_BRANCH)
static var _silent := RegEx.create_from_string(SILENT)
static var _wait := RegEx.create_from_string(WAIT)
static var _article_code := RegEx.create_from_string(ARTICLE_CODE)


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


## Each article code of `text` before a value `name_of(code)` names (the
## value's code, `ITEM2(0002)`, gives `item`, or null) as that value's
## article, `{article:definite_capital:item}`; the others left as written.
static func articles(text: String, name_of: Callable) -> String:
	return _replace(
		_article_code,
		text,
		func(found: RegExMatch) -> String:
			var named: Variant = name_of.call(found.get_string(2))
			if named == null:
				return found.get_string()
			return "{article:%s:%s}" % [ARTICLE_FORMS[found.get_string(1)], named]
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
## article, a particle) and the silent codes show nothing, as `say()` does.
static func values(text: String) -> String:
	return say(
		_code,
		text,
		func(found: RegExMatch) -> String:
			if _silent.search(found.get_string()) != null:
				return ""
			var named := value_name(found.get_string(1), found.get_string(2))
			return "{%s}" % named if not named.is_empty() else ""
	)


## Each code of `text` that `pattern` finds, as `fill(found)` says it. One
## said nothing leaves one space where it stood between two, none at a line's
## start (STU-451); the spaces the line writes itself stay.
static func say(pattern: RegEx, text: String, fill: Callable) -> String:
	var result := ""
	var from := 0
	for found: RegExMatch in pattern.search_all(text):
		result += text.substr(from, found.get_start() - from)
		from = found.get_end()
		var said := str(fill.call(found))
		result += said
		if not said.is_empty():
			continue
		var next := text.substr(from, 1)
		if next == " " and (result.is_empty() or result.right(1) in [" ", "\n"]):
			from += 1
		elif next == NO_BREAK_SPACE:
			# The space before French's marks is the one kept.
			result = result.trim_suffix(" ")
	return result + text.substr(from)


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


## A plural branch in a line said for one: an item's (`item`, the value
## the branch is on, or null) number, `{item_plural?more|one}` (STU-106);
## else one, always.
static func for_one(item: Variant, lengths: int, after: String) -> String:
	if item == null:
		return singular(lengths, after)
	return plural("%s_plural" % item, lengths, after)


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
