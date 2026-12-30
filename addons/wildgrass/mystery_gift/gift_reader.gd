## Reads mystery gifts, from the game's files or from outside alike: nothing
## in one is trusted. A gift with one wrong part is left out whole, logged.
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Codes := preload("res://addons/wildgrass/mystery_gift/gift_codes.gd")

const CHANNEL := &"mystery_gift"
## The most gifts read from one list.
const MAX_GIFTS := 200
## The most items, Pokémon and eggs in one gift.
const MAX_REWARDS := 30
## The most of one item a line gives.
const MAX_COUNT := 999
const MAX_TITLE := 64
const MAX_LANGUAGES := 50
const MAX_ID := 64
## The most letters of a nickname, of a trainer's name.
const MAX_NAME := 20
## The signs of the messages' tags and placeholders: a text with one could do
## something as it is shown, or show what it should not.
const MARKUP := "[]{}\\"
const MAX_TRAINER_ID := 0xFFFFFFFF
const GIFT_KEYS: Array[String] = ["giftId", "title", "items", "creatures", "eggs", "code"]
const CREATURE_LEVEL := 5
const EGG_LEVEL := 1
## A move's place left as the Pokémon's level gives it; emptied.
const MOVE_KEPT := "__undef__"
const MOVE_REMOVED := "__remove__"

@warning_ignore("shadowed_global_identifier") var log: _Log

var _items: WgItemsService
var _species: WgSpeciesService
var _moves: WgMovesService
var _abilities: WgAbilitiesService
var _natures: WgNaturesService
var _maker: WgPokemonService
## What is wrong with the gift being read; the first problem found.
var _problem := ""
var _gift_id := RegEx.create_from_string("^[A-Za-z0-9_.-]+$")
var _data_id := RegEx.create_from_string("^[^\\x00-\\x1f/\\\\:.]+$")


func _init(
	logger: _Log,
	items: WgItemsService,
	species: WgSpeciesService,
	moves: WgMovesService,
	abilities: WgAbilitiesService,
	natures: WgNaturesService,
	maker: WgPokemonService
) -> void:
	log = logger
	_items = items
	_species = species
	_moves = moves
	_abilities = abilities
	_natures = natures
	_maker = maker


## The gifts of `listed`, in order; one that is wrong, or whose id came
## before, is logged and left out.
func read_list(listed: Array, source: String) -> Array[WgMysteryGift]:
	var found: Array[WgMysteryGift] = []
	var known: Dictionary[StringName, bool] = {}
	if listed.size() > MAX_GIFTS:
		_warn("%s: %d gifts, only the first %d are read" % [source, listed.size(), MAX_GIFTS])
	for index in mini(listed.size(), MAX_GIFTS):
		var gift := read(listed[index], "%s, gift %d" % [source, index + 1])
		if gift == null:
			continue
		if known.has(gift.id):
			_warn("%s: a second gift '%s' left out" % [source, gift.id])
			continue
		known[gift.id] = true
		found.append(gift)
	return found


## The gift `data` describes; null, logged, if any part of it is wrong.
func read(data: Variant, source: String) -> WgMysteryGift:
	_problem = ""
	var gift := WgMysteryGift.new()
	if data is Dictionary:
		var given: Dictionary = data
		gift.id = _read_gift_id(given.get("giftId"))
		if _problem.is_empty():
			source += " '%s'" % gift.id
		gift.title = _read_title(given.get("title"))
		gift.code = _read_code(given.get("code"))
		_read_items(gift, _list(given, "items"))
		_read_all_pokemon(gift, _list(given, "creatures"), false)
		_read_all_pokemon(gift, _list(given, "eggs"), true)
		if gift.items.is_empty() and gift.pokemon.is_empty():
			_refuse("it holds nothing")
		_tell_unknown(given, GIFT_KEYS, source)
	else:
		_refuse("not an object")
	if not _problem.is_empty():
		_warn("%s left out: %s" % [source, _problem])
		return null
	return gift


func _read_gift_id(value: Variant) -> StringName:
	var number: Variant = _whole(value, 0, MAX_TRAINER_ID)
	var text: String = str(number) if number != null else (value if value is String else "")
	if text.length() > MAX_ID or _gift_id.search(text) == null:
		_refuse("giftId must be letters, digits, _, - or ., %d at most" % MAX_ID)
		return &""
	return StringName(text)


func _read_title(value: Variant) -> Variant:
	if not value is Dictionary:
		return _read_text(value, "title", MAX_TITLE)
	var given: Dictionary = value
	if given.is_empty() or given.size() > MAX_LANGUAGES:
		_refuse("title must give 1 to %d languages" % MAX_LANGUAGES)
		return ""
	var titles := {}
	for language: Variant in given:
		var code := _read_text(language, "title's language", MAX_NAME)
		titles[code] = _read_text(given[language], "title", MAX_TITLE)
	return titles


func _read_code(value: Variant) -> String:
	if value == null:
		return ""
	if not value is String or not _Codes.is_fingerprint(value):
		_refuse("code must be the fingerprint make_code.gd gives, not the code itself")
		return ""
	return value


func _read_items(gift: WgMysteryGift, listed: Array) -> void:
	for entry: Variant in listed:
		if not entry is Dictionary:
			_refuse("each item must be an object {id, count}")
			return
		var given: Dictionary = entry
		var id := _read_known(given.get("id"), "item", _items.has)
		var count := _read_whole(_given(given, "count", 1), "an item's count", 1, MAX_COUNT)
		gift.items[id] = gift.items.get(id, 0) + count


func _read_all_pokemon(gift: WgMysteryGift, listed: Array, are_eggs: bool) -> void:
	for entry: Variant in listed:
		if not entry is Dictionary:
			_refuse("each Pokémon must be an object {id, level…}")
			return
		if not _problem.is_empty():
			return
		gift.pokemon.append(_read_pokemon(entry, are_eggs))


func _read_pokemon(given: Dictionary, is_egg: bool) -> Dictionary:
	var species := _read_known(given.get("id"), "species", _species.has)
	var options := {}
	var level := _read_whole(
		_given(given, "level", EGG_LEVEL if is_egg else CREATURE_LEVEL),
		"level",
		1,
		_maker.config().max_level
	)
	for key: Variant in given:
		var value: Variant = given[key]
		if value != null and str(key) not in ["id", "level"]:
			_read_option(options, str(key), value, species)
	return {"species": species, "level": level, "egg": is_egg, "options": options}


## Puts in `options` what `key` of a Pokémon gives the Pokémon maker.
func _read_option(options: Dictionary, key: String, value: Variant, species: StringName) -> void:
	match key:
		"shiny", "no_shiny":
			if not value is bool:
				_refuse("%s must be true or false" % key)
			elif value and options.get("shiny") != false:
				options["shiny"] = key == "shiny"
		"form":
			options["form"] = _read_form(value, species)
		"gender":
			options["gender"] = _read_whole(value, key, 0, 2)
		"nature":
			options["nature"] = _read_nature(value)
		"given_name":
			options["nickname"] = _read_text(value, key, MAX_NAME)
		"trainer_name":
			options["trainer_name"] = _read_text(value, key, MAX_NAME)
		"trainer_id":
			options["trainer_id"] = _read_whole(value, key, 0, MAX_TRAINER_ID)
		"captured_with":
			options["ball"] = _read_known(value, "item", _items.has)
		"item":
			options["held_item"] = _read_known(value, "item", _items.has)
		"ability":
			options["ability"] = _read_known(value, "ability", _abilities.has)
		"loyalty":
			options["friendship"] = _read_whole(value, key, 0, WgPokemon.MOST_FRIENDSHIP)
		"stats":
			options["ivs"] = _read_stats(value, key, 31)
		"bonus":
			options["evs"] = _read_stats(value, key, _maker.config().max_ev)
			var total := 0
			for points: int in (options["evs"] as Dictionary).values():
				total += points
			if total > _maker.config().max_ev_total:
				_refuse("bonus adds up to %d, over %d" % [total, _maker.config().max_ev_total])
		"moves":
			options["moves"] = _read_moves(value)
		_:
			_warn("the key %s of the Pokémon '%s' is not known: ignored" % [_shown(key), species])


func _read_form(value: Variant, species: StringName) -> int:
	var form := _read_whole(value, "form", 0, 9999)
	if _problem.is_empty() and _species.find(species).find_form(form) == null:
		_refuse("'%s' has no form %d" % [species, form])
	return form


## A nature's id, or its number.
func _read_nature(value: Variant) -> Variant:
	if value is String:
		return _read_known(value, "nature", _natures.has)
	return _read_whole(value, "nature", 0, _natures.count() - 1)


## Six numbers in the order of `WgPokemon.STATS`; null leaves one as drawn.
func _read_stats(value: Variant, key: String, most: int) -> Dictionary:
	var stats := {}
	var given: Array = value if value is Array else []
	if given.size() != WgPokemon.STATS.size():
		_refuse("%s must be a list of %d numbers" % [key, WgPokemon.STATS.size()])
		return stats
	for index in given.size():
		if given[index] != null:
			stats[WgPokemon.STATS[index]] = _read_whole(given[index], key, 0, most)
	return stats


## The moves as the Pokémon maker takes them, from the first place.
func _read_moves(value: Variant) -> Array:
	var moves := []
	if not value is Array or (value as Array).size() > WgPokemon.MOVES:
		_refuse("moves must be a list of %d at most" % WgPokemon.MOVES)
		return moves
	for move: Variant in value as Array:
		if move == null or move is String and move == MOVE_KEPT:
			moves.append(null)
		elif move is String and move == MOVE_REMOVED:
			moves.append(&"")
		else:
			moves.append(_read_known(move, "move", _moves.has))
	return moves


## The list `key` of a gift, empty if it gives none; what is read so far and
## it hold `MAX_REWARDS` at most.
func _list(given: Dictionary, key: String) -> Array:
	var value: Variant = given.get(key)
	if value == null:
		return []
	if not value is Array:
		_refuse("%s must be a list" % key)
		return []
	var rewards := 0
	for name: String in ["items", "creatures", "eggs"]:
		if given.get(name) is Array:
			rewards += (given[name] as Array).size()
	if rewards > MAX_REWARDS:
		_refuse("it holds %d things, over %d" % [rewards, MAX_REWARDS])
		return []
	return value


## The id `value` of a thing the game has (`has`).
func _read_known(value: Variant, kind: String, has: Callable) -> StringName:
	if value is String and (value as String).length() <= MAX_ID and _data_id.search(value) != null:
		if has.call(StringName(value as String)):
			return StringName(value as String)
	_refuse("the game has no %s %s" % [kind, _shown(value)])
	return &""


## A text of 1 to `most` letters, none of `MARKUP`, its control characters
## dropped.
func _read_text(value: Variant, key: String, most: int) -> String:
	var text := ""
	for letter in value as String if value is String else "":
		var number := letter.unicode_at(0)
		if letter in MARKUP:
			_refuse("%s must be plain, without %s" % [key, letter])
		if number >= 0x20 and not (number >= 0x7F and number < 0xA0):
			text += letter
		if text.length() > most:
			break
	text = text.strip_edges()
	if text.is_empty() or text.length() > most:
		_refuse("%s must be a text of 1 to %d letters" % [key, most])
	return text


## What `data` gives for `key`; null is as not given.
static func _given(data: Dictionary, key: String, default: Variant) -> Variant:
	var value: Variant = data.get(key)
	return default if value == null else value


func _read_whole(value: Variant, key: String, least: int, most: int) -> int:
	var number: Variant = _whole(value, least, most)
	if number == null:
		_refuse(
			"%s must be a whole number from %d to %d, not %s" % [key, least, most, _shown(value)]
		)
		return least
	return number


## `value` as a whole number from `least` to `most`; null if it is not one.
## JSON gives every number as a float: looked at before it is made an int.
static func _whole(value: Variant, least: int, most: int) -> Variant:
	if value is int and value >= least and value <= most:
		return value
	if value is float and value >= least and value <= most and value == floorf(value):
		return int(value)
	return null


func _tell_unknown(given: Dictionary, known: Array[String], source: String) -> void:
	for key: Variant in given:
		if str(key) not in known:
			_warn("%s: the key %s is not known: ignored" % [source, _shown(key)])


## A value from outside, short enough for a log line.
static func _shown(value: Variant) -> String:
	return JSON.stringify(value).left(60)


func _refuse(problem: String) -> void:
	if _problem.is_empty():
		_problem = problem


func _warn(message: String) -> void:
	log.warn(CHANNEL, message)
