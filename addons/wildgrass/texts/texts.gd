## The language of the game, and the texts it shows, placeholders filled.
class_name WgTextsService
extends RefCounted

## The language changed.
signal language_changed(code: String)

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")

## What every key of the engine's own words begins with: the engine writes
## none of them, a game gives them in its translations.
const KEY_PREFIX := "wg."
## The key of what the language writes between groups of three digits of an
## amount of money ("," in English): the game's words; none, digits only.
const GROUP_KEY := "wg.number.group"

static var _placeholder: RegEx

@warning_ignore("shadowed_global_identifier") var log: _Log
## The current language: Godot's locale.
var language: String:
	get:
		return TranslationServer.get_locale()
	set(code):
		if code == TranslationServer.get_locale():
			return
		TranslationServer.set_locale(code)
		language_changed.emit(TranslationServer.get_locale())

var _paths: _Paths
var _config: _ConfigRegistry
var _hooks: _Hooks
var _warned: Dictionary[String, bool] = {}
var _values: Dictionary[StringName, Variant] = {}
## Placeholders plugins add: name -> callable given the argument.
var _placeholders: Dictionary[String, Callable] = {}
## Name -> callable given the argument and a language, true if the
## placeholder has a text of its own in it.
var _givens: Dictionary[String, Callable] = {}


func _init(
	paths: _Paths, logger: _Log, config_registry: _ConfigRegistry, hook_registry: _Hooks
) -> void:
	_paths = paths
	log = logger
	_config = config_registry
	_hooks = hook_registry


## Sets the default language of the config, if it has one.
func apply_default() -> void:
	var code := config().default
	if not code.is_empty():
		language = code


## The languages the player may choose, in order.
func languages() -> Array[String]:
	var codes := config().choosable
	if not codes.is_empty():
		return codes.duplicate()
	var loaded: Array[String] = []
	loaded.assign(TranslationServer.get_loaded_locales())
	return loaded


## The name of a language, written in that language if the config gives it,
## else Godot's.
func language_name(code: String) -> String:
	var settings := config()
	var index := settings.choosable.find(code)
	if index >= 0 and index < settings.names.size() and not settings.names[index].is_empty():
		return settings.names[index]
	return TranslationServer.get_locale_name(code)


## Sets the value of `{name}`: anything shown as text, or a Callable called
## each time it is shown. `null` removes it.
func set_value(value_name: StringName, value: Variant) -> void:
	if value == null:
		_values.erase(value_name)
	else:
		_values[value_name] = value


## The value of `{name}`: the one set, then the `text_value` filter hook.
## `null` if there is none.
func value(value_name: StringName) -> Variant:
	var found: Variant = _values.get(value_name)
	if found is Callable:
		found = (found as Callable).call()
	return _hooks.filter(&"text_value", found, [value_name])


## `text` with its placeholders filled: `{name}`, `{name?yes|no}`,
## `{key:action}`, `{article:form:name}`, and those plugins add; the filter
## hook `text_tokens(text)` may rewrite it first.
## With `escape`, what values put in is escaped for messages: it never reads
## as a tag. `values` come first: one text's own.
func format(text: String, escape := false, values := {}) -> String:
	text = str(_hooks.filter(&"text_tokens", text))
	return _replace(_pattern(), text, _fill_placeholder.bind(escape, values))


## `values` as a text takes them: each text a label, a name's gender beside
## it. A value that is a key ending `.name` (`item.scizorite.name`) whose
## `.gender` the language gives (`item.scizorite.gender`: `m`, `f`, then `p`
## when plural, `'` when it elides on an h, `*` when it does not on a
## vowel) adds `<name>_gender`, and
## `<name>_plural` true when plural, for `{article:form:name}`.
func named(values: Dictionary) -> Dictionary:
	var made := {}
	for value_name: Variant in values:
		var given: Variant = values[value_name]
		made[value_name] = label(given) if given is String else given
		if not given is String or not str(given).ends_with(".name"):
			continue
		var gender_key := str(given).trim_suffix(".name") + ".gender"
		var gender := String(TranslationServer.translate(gender_key))
		if gender != gender_key and not gender.is_empty():
			made["%s_gender" % value_name] = gender
			made["%s_plural" % value_name] = gender.contains("p")
	return made


## `amount` of money as the language read writes it: its digits grouped by
## three with the game's `wg.number.group` ("12,000"); none given, digits
## only. A value `{money}` that is a whole number is written so.
func money(amount: int) -> String:
	var digits := str(absi(amount))
	var group := String(TranslationServer.translate(GROUP_KEY))
	if group != GROUP_KEY and not group.is_empty():
		for at in range(digits.length() - 3, 0, -3):
			digits = digits.insert(at, group)
	return ("-" if amount < 0 else "") + digits


## A label of the game, or a key of the engine's words (`wg.menu.bag`):
## translated through Godot's translations, then its placeholders filled.
func label(text: String, values := {}) -> String:
	return format(translate(text), false, values)


## `text` through Godot's translations. A key of the engine's words with no
## translation stays as written, logged once: the game has not given it.
func translate(text: String) -> String:
	var translated := String(TranslationServer.translate(text))
	if translated == text and is_key(text):
		_warn_once("no text for %s: give it in the game's translations" % text)
	return translated


## True if `text` is a key of the engine's words.
static func is_key(text: String) -> bool:
	return text.begins_with(KEY_PREFIX) and not text.contains(" ")


## A label as `label()` gives it, in language `code` instead of the one
## shown: Godot's translations and the placeholders alike. Nothing that
## follows the language is told.
func label_in(code: String, text: String, values := {}) -> String:
	var main := TranslationServer.get_or_add_domain(&"")
	var before := main.get_locale_override()
	main.set_locale_override(code)
	var result := label(text, values)
	main.set_locale_override(before)
	return result


## True if `text` has its own words in language `code`, not another's in
## their place: each placeholder that can tell has a text of its own there,
## and what is written around them is translated to `code`, or is written in
## `code`: the fallback locale (the texts' own language), or a language with
## no translation at all.
func is_given_in(code: String, text: String) -> bool:
	if text.strip_edges().is_empty():
		return false
	for found in _pattern().search_all(text):
		var given: Callable = _givens.get(found.get_string(1), Callable())
		if given.is_valid() and not bool(given.call(found.get_string(2), code)):
			return false
	if _pattern().sub(text, "", true).strip_edges().is_empty():
		return true
	if (
		not TranslationServer.has_translation_for_locale(code, true)
		or TranslationServer.compare_locales(code, _written_in()) >= 5
	):
		return true
	# A language's texts may come in several translations (the game's words,
	# the data's): any of them gives it.
	for translation: Translation in TranslationServer.find_translations(code, false):
		if not String(translation.get_message(text)).is_empty():
			return true
	return false


## The language texts are written in: Godot's fallback locale.
static func _written_in() -> String:
	return str(ProjectSettings.get_setting("internationalization/locale/fallback", "en"))


## The language texts are read in now: the one shown, or `label_in()`'s
## while it reads. A placeholder that picks a language asks it.
func reading_language() -> String:
	var override := TranslationServer.get_or_add_domain(&"").get_locale_override()
	return override if not override.is_empty() else TranslationServer.get_locale()


## `{name}`, `{name:argument}`, `{name?if true|if false}`.
static func _pattern() -> RegEx:
	if _placeholder == null:
		_placeholder = RegEx.create_from_string(
			"\\{(\\w+)(?::([^{}?|]*))?(?:\\?([^{}|]*)\\|([^{}]*))?\\}"
		)
	return _placeholder


## Adds a placeholder `{name:argument}`: `callable` is given the argument and
## returns what shows, or null to leave it as written. A name taken again is
## replaced. `given`, if any, is given the argument and a language, and says
## whether the placeholder has a text of its own in it (`is_given_in()`).
func add_placeholder(placeholder_name: String, callable: Callable, given := Callable()) -> void:
	_placeholders[placeholder_name] = callable
	if given.is_valid():
		_givens[placeholder_name] = given
	else:
		_givens.erase(placeholder_name)


func config() -> WgLanguageConfig:
	return _config.get_config(&"language") as WgLanguageConfig


func _warn_once(message: String) -> void:
	if _warned.has(message):
		return
	_warned[message] = true
	log.warn(&"texts", message)


static func _replace(pattern: RegEx, text: String, fill: Callable) -> String:
	var result := ""
	var from := 0
	for found: RegExMatch in pattern.search_all(text):
		result += text.substr(from, found.get_start() - from) + str(fill.call(found))
		from = found.get_end()
	return result + text.substr(from)


func _fill_placeholder(found: RegExMatch, escape: bool, values: Dictionary) -> String:
	var value_name := found.get_string(1)
	var argument := found.get_string(2)
	var shown: Variant = null
	if _placeholders.has(value_name) and not argument.is_empty():
		shown = (_placeholders[value_name] as Callable).call(argument)
	elif value_name == "key" and not argument.is_empty():
		shown = _key_name(argument)
	elif value_name == "article" and not argument.is_empty():
		shown = _article(argument.get_slice(":", 0), argument.get_slice(":", 1), values)
	elif argument.is_empty():
		shown = values[value_name] if values.has(value_name) else value(StringName(value_name))
	if shown == null and found.get_start(3) >= 0 and argument.is_empty():
		# A branch on a value never set takes its second form: a plural not
		# said is one, as Studio's.
		return found.get_string(4)
	if shown == null:
		_warn_once("no value for %s" % found.get_string())
		return found.get_string()
	if found.get_start(3) >= 0:
		return found.get_string(3) if _is_true(shown) else found.get_string(4)
	if value_name == "money" and shown is int:
		return _escaped(money(shown), escape)
	return _escaped(str(shown), escape)


## The article `form` of the noun value `named` gives (TXT-021): the
## game's `wg.article.<form>.plural`, `.elided`, `.f` or `.m`, as the
## value's `<named>_gender` asks; "" with no gender. A form with `.any` asks
## no gender: `.elided` before a vowel, else it.
func _article(form: String, named: String, values: Dictionary) -> String:
	var gender_name := "%s_gender" % named
	var given: Variant = (
		values[gender_name] if values.has(gender_name) else value(StringName(gender_name))
	)
	var gender := str(given) if given != null else ""
	var base := "wg.article.%s." % form
	var any := String(TranslationServer.translate(base + "any"))
	var asks := any == base + "any"
	if asks and gender.is_empty():
		return ""
	if asks and gender.contains("p"):
		return translate(base + "plural")
	var noun := str(values[named] if values.has(named) else value(StringName(named)))
	if gender.contains("'") or (elides(noun) and not gender.contains("*")):
		var elided := String(TranslationServer.translate(base + "elided"))
		if elided != base + "elided":
			return elided
	return translate(base + ("f" if gender.begins_with("f") else "m")) if asks else any


## True if `noun` begins with a vowel, accented or not, whatever its case:
## an article before it elides.
static func elides(noun: String) -> bool:
	return not noun.is_empty() and noun[0].to_lower() in "aeiouyàâäéèêëîïôöùûüÿœæ"


## The key bound to `action`, else its first input, through the `key_name`
## filter hook. `null` for an unknown action.
func _key_name(action: String) -> Variant:
	if not InputMap.has_action(action):
		return null
	var events := InputMap.action_get_events(action)
	var shown := ""
	for event: InputEvent in events:
		var key := event as InputEventKey
		if key != null:
			var code := (
				key.keycode
				if key.keycode != KEY_NONE
				else DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
			)
			shown = OS.get_keycode_string(code)
			break
	if shown.is_empty() and not events.is_empty():
		shown = events[0].as_text()
	return _hooks.filter(&"key_name", shown, [action])


static func _is_true(shown: Variant) -> bool:
	match typeof(shown):
		TYPE_BOOL:
			return shown
		TYPE_INT, TYPE_FLOAT:
			return shown != 0
		TYPE_STRING, TYPE_STRING_NAME:
			return not str(shown).is_empty()
	return true


static func _escaped(shown: String, escape: bool) -> String:
	return shown.replace("[", "[lb]") if escape else shown
