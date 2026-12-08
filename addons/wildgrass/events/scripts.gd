## Compiles the events' scripts (feature 22), each once: a script's lines,
## or a condition's expression, wrapped in a class extending the project's
## script context. The events service owns it.
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
## Lines before a script's first in the class it is wrapped in.
const HEADER_LINES := 3
## A script is a few lines, often written by an importer: typing warnings,
## errors in the engine's own code, do not stop it.
const IGNORED := (
	'@warning_ignore_start("untyped_declaration", '
	+ '"inferred_declaration", "unsafe_property_access", '
	+ '"unsafe_method_access", "unsafe_call_argument", '
	+ '"unsafe_cast", "unused_variable", "unused_parameter", '
	+ '"unused_local_constant", "shadowed_variable", '
	+ '"shadowed_global_identifier", "return_value_discarded", '
	+ '"standalone_expression", "integer_division", '
	+ '"narrowing_conversion", "redundant_await", '
	+ '"inference_on_variant", "unsafe_void_return")'
)

var log: _Log

## Compiled scripts, by their context's path, kind and text.
var _compiled: Dictionary[String, GDScript] = {}
var _failed: Dictionary[String, bool] = {}
## Failed when prepared ahead, its place not yet logged.
var _unlogged: Dictionary[String, bool] = {}
## The classes holding scripts compiled together: a script compiled in one
## lives only as long as the class holding it.
var _together: Array[GDScript] = []
var _context_problem_logged := false


func _init(logger: _Log) -> void:
	log = logger


## The project's script context: the setting's script if it extends
## `WgScriptContext`, else that one (logged once).
func context_script() -> Script:
	var path := str(ProjectSettings.get_setting(WgScriptContext.SETTING, ""))
	if path.is_empty():
		return WgScriptContext
	var script := load(path) as Script if ResourceLoader.exists(path) else null
	if script != null and _extends(script, WgScriptContext):
		return script
	if not _context_problem_logged:
		_context_problem_logged = true
		log.error(
			&"events",
			(
				"%s: %s is not a script extending WgScriptContext; using WgScriptContext"
				% [WgScriptContext.SETTING, path]
			)
		)
	return WgScriptContext


## A context running `source` (a script's lines, or a condition's expression
## if `condition`), bound to `events`, `run`, `event` and `kept`; null if it
## does not compile (logged once, with `place`).
func make(
	source: String,
	condition: bool,
	place: String,
	events: WgEventsService,
	run: _Run,
	event: WgEvent,
	kept: Dictionary
) -> WgScriptContext:
	var compiled := _compile(source, condition, place)
	if compiled == null:
		return null
	var made := compiled.new() as WgScriptContext
	made.bind(events, run, event, kept)
	return made


## Compiles `source` now, unless it is already: it runs at once when asked.
## One that does not compile is logged when asked, with its place.
func prepare(source: String, condition: bool) -> void:
	var key := _key(source, condition)
	if _compiled.has(key) or _failed.has(key):
		return
	var made := _build(source, condition)
	if made != null:
		_compiled[key] = made
	else:
		_unlogged[key] = true


## Compiles every one of `entries` (`[source, condition]`) not compiled yet,
## together: each its own class inside one, so the project's script context
## is read once for them all. Compiling a script reads its context whole,
## some milliseconds each time, however short the script. A lone one is
## compiled alone. False, nothing kept, if one of them does not compile.
func prepare_all(entries: Array[Array]) -> bool:
	var keys: Array[String] = []
	var text := "extends RefCounted\n%s\n" % IGNORED
	var context := context_script().resource_path
	for entry in entries:
		var source: String = entry[0]
		var key := _key(source, entry[1])
		if _compiled.has(key) or _failed.has(key) or _unlogged.has(key) or key in keys:
			continue
		# A string over several lines would gain the inner class's indent.
		if source.contains('"""') or source.contains("'''") or entries.size() == 1:
			prepare(source, entry[1])
			continue
		text += 'class S%d extends "%s":\n' % [keys.size(), context]
		text += _body(source, entry[1]).indent("\t")
		keys.append(key)
	if keys.is_empty():
		return true
	var made := GDScript.new()
	made.source_code = text
	if made.reload() != OK:
		return false
	_together.append(made)
	var inner := made.get_script_constant_map()
	for index in keys.size():
		_compiled[keys[index]] = inner[StringName("S%d" % index)]
	return true


func _key(source: String, condition: bool) -> String:
	return "%s\n%s\n%s" % [context_script().resource_path, "check" if condition else "run", source]


## `source` wrapped and compiled, or null; logs nothing (Godot does).
func _build(source: String, condition: bool) -> GDScript:
	var text := 'extends "%s"\n%s\n' % [context_script().resource_path, IGNORED]
	text += _body(source, condition)
	var made := GDScript.new()
	made.source_code = text
	return made if made.reload() == OK else null


## The method `source` is wrapped in: `run()`, or `check()` if `condition`.
static func _body(source: String, condition: bool) -> String:
	if condition:
		# Untyped: an answer that is not true or false is seen as it is.
		return "func check():\n\treturn (%s\n\t)\n" % source.strip_edges()
	var text := "func run() -> void:\n"
	for line in source.split("\n"):
		text += "\t" + line + "\n"
	return text + "\tpass\n"


func _compile(source: String, condition: bool, place: String) -> GDScript:
	var key := _key(source, condition)
	if _compiled.has(key):
		return _compiled[key]
	if _failed.has(key):
		return null
	var made: GDScript = null if _unlogged.has(key) else _build(source, condition)
	_unlogged.erase(key)
	if made == null:
		_failed[key] = true
		log.error(
			&"events",
			(
				(
					"%s: its script does not compile (Godot's error above; the "
					+ "script's line n is its line n + %d)"
				)
				% [place, HEADER_LINES]
			)
		)
		return null
	_compiled[key] = made
	return made


static func _extends(script: Script, base: Script) -> bool:
	var current := script
	while current != null:
		if current == base:
			return true
		current = current.get_base_script()
	return false
