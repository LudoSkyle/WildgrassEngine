## Studio's text variables, as its scripts set them (feature 22): `[TEAM]`
## in a message is `{team}` (the importer writes it so), its value one of
## the texts service's. The Studio layer's.
extends RefCounted

const _Codes := preload("res://addons/wildgrass/studio/studio_codes.gd")

## How many plural branches a text has at most, as the reference's.
const PLURALS := 8

var _texts: WeakRef
## The variables set, for `reset_variables()`.
var _set: Dictionary[StringName, bool] = {}


func _init(texts: WgTextsService) -> void:
	_texts = weakref(texts)


## Gives `token` (`[TEAM]`) its `value`, shown as text.
func set_variable(token: String, value: Variant) -> void:
	var texts: WgTextsService = _texts.get_ref()
	if texts == null:
		return
	var name := name_of(token)
	texts.set_value(name, str(value))
	_set[name] = true


## Studio's plural branches (`{plural_n?…|…}`): branch `value_or_index` (a
## number) said for more than one or not as `value`; else every branch as
## `value_or_index`, as the reference's `set_plural`.
func set_plural(value_or_index: Variant = true, value := true) -> void:
	var texts: WgTextsService = _texts.get_ref()
	if texts == null:
		return
	var indexes: Array = [value_or_index] if value_or_index is int else range(PLURALS)
	for index: int in indexes:
		var name := StringName("plural_%d" % index)
		texts.set_value(name, value if value_or_index is int else bool(value_or_index))
		_set[name] = true


## Takes `token`'s value back.
func unset_variable(token: String) -> void:
	var texts: WgTextsService = _texts.get_ref()
	if texts != null:
		texts.set_value(name_of(token), null)
	_set.erase(name_of(token))


## Takes back every variable set.
func reset_variables() -> void:
	var texts: WgTextsService = _texts.get_ref()
	for name: StringName in _set:
		if texts != null:
			texts.set_value(name, null)
	_set.clear()


## The placeholder `token` is in messages: `[TEAM]` is `team`, and
## `[VAR ITEM2(0001)]` `item2_1`, as Studio's codes are converted.
static func name_of(token: String) -> StringName:
	var coded := RegEx.create_from_string("^" + _Codes.CODE + "$").search(token)
	if coded != null:
		return StringName(_Codes.value_name(coded.get_string(1), coded.get_string(2)))
	return StringName(token.trim_prefix("[").trim_suffix("]").to_lower())
