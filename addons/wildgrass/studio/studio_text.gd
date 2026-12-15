## Studio's text variables, as its scripts set them (feature 22): `[TEAM]`
## in a message is `{team}` (the importer writes it so), its value one of
## the texts service's. The Studio layer's.
extends RefCounted

const _Codes := preload("res://addons/wildgrass/studio/studio_codes.gd")
const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

## How many plural branches a text has at most, as the reference's.
const PLURALS := 8
## The reference's `Text::NUMXR`: every number code (`[VAR NUM1(0000)]` to
## `[VAR NUM7(0007)]`) at once, as its pattern matches them.
const NUMXR := "[VAR NUMXR]"
## The number codes `NUMXR` sets: `NUM1` to `NUM7`, each index 0 to 7.
const NUMBER_CODES := 7
const NUMBER_INDEXES := 8

var _texts: WeakRef
## The variables set, for `reset_variables()`.
var _set: Dictionary[StringName, bool] = {}


func _init(texts: WgTextsService) -> void:
	_texts = weakref(texts)


## Gives `token` (`[TEAM]`) its `value`, shown as text; `NUMXR`, every
## number code.
func set_variable(token: String, value: Variant) -> void:
	var texts: WgTextsService = _texts.get_ref()
	if texts == null:
		return
	for name in _names_of(token):
		texts.set_value(name, str(value))
		_set[name] = true


## The reference's `set_pknick`: `[VAR PKNICK(000n)]`, `index` n, says
## `pokemon`'s name (a Pokémon as Studio's scripts see it, the engine's, or
## a text; feature 36).
func set_pknick(pokemon: Variant, index := 0) -> void:
	var texts: WgTextsService = _texts.get_ref()
	if texts == null:
		return
	var named: Variant = pokemon
	if named is _StudioPokemon:
		named = (named as _StudioPokemon).pokemon
	if named is WgPokemon:
		named = texts.label((named as WgPokemon).display_name())
	var value_name := StringName(_Codes.value_name("PKNICK", "%04x" % index))
	texts.set_value(value_name, str(named))
	_set[value_name] = true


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
	for name in _names_of(token):
		if texts != null:
			texts.set_value(name, null)
		_set.erase(name)


## Takes back every variable set.
func reset_variables() -> void:
	var texts: WgTextsService = _texts.get_ref()
	for name: StringName in _set:
		if texts != null:
			texts.set_value(name, null)
	_set.clear()


## The placeholders `token` names: its own (`name_of()`), or with `NUMXR`
## every number code's.
static func _names_of(token: String) -> Array[StringName]:
	var names: Array[StringName] = []
	if token != NUMXR:
		names.append(name_of(token))
		return names
	for code in range(1, NUMBER_CODES + 1):
		for index in NUMBER_INDEXES:
			names.append(StringName("num%d_%d" % [code, index]))
	return names


## The placeholder `token` is in messages: `[TEAM]` is `team`, and
## `[VAR ITEM2(0001)]` `item2_1`, as Studio's codes are converted.
static func name_of(token: String) -> StringName:
	var coded := RegEx.create_from_string("^" + _Codes.CODE + "$").search(token)
	if coded != null:
		return StringName(_Codes.value_name(coded.get_string(1), coded.get_string(2)))
	return StringName(token.trim_prefix("[").trim_suffix("]").to_lower())
