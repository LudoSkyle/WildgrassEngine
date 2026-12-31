# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## The mystery gifts: Pokémon, eggs and items received by a code, from a
## list, or by a script, each once a game. A gift is received whole or not at
## all, then the game is saved. The gifts are the game's own (the
## `mystery_gifts` config) and those of the list at its `url`, or of `source`,
## if the game sets one.
class_name WgMysteryGiftsService
extends RefCounted

## A gift became the player's (`received()`'s entry), just before the game is
## saved: what a handler changes is saved with it.
signal gift_received(gift: Dictionary)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Reader := preload("res://addons/wildgrass/mystery_gift/gift_reader.gd")
const _Codes := preload("res://addons/wildgrass/mystery_gift/gift_codes.gd")
const _OnlineList := preload("res://addons/wildgrass/mystery_gift/online_list.gd")

const CHANNEL := &"mystery_gift"


## A question to the source, until it is answered or given up.
class Question:
	extends RefCounted

	signal finished

	var is_finished := false
	var is_cancelled := false
	var answer: Variant

	func finish(found: Variant, cancelled := false) -> void:
		is_finished = true
		is_cancelled = cancelled
		answer = found
		finished.emit()


@warning_ignore("shadowed_global_identifier") var log: _Log
## Where gifts come from besides the game's files, in place of the list at
## the config's `url`. Neither: nothing is ever asked outside the game.
var source: WgMysteryGiftSource
## Writes the game once a gift is received: the engine gives it. Held
## weakly: it holds the save, which holds this service's part.
var autosave: WgAutosave:
	get:
		return _autosave.get_ref() as WgAutosave if _autosave != null else null
	set(value):
		_autosave = weakref(value) if value != null else null

## Opens the menu's screen: the engine gives it.
var screens: WgScreensService

var _autosave: WeakRef
var _config: _ConfigRegistry
var _reader: _Reader
var _bag: WgBagService
var _party: WgPartyService
var _maker: WgPokemonService
var _online_list: _OnlineList
## The source of the question asked.
var _asked: WgMysteryGiftSource
## The game's gifts, read from `_read_from`.
var _gifts: Array[WgMysteryGift] = []
var _read_from: WgMysteryGiftsConfig
## What was received, in order, each `{id, title, pokemon, items}`.
var _received: Array[Dictionary] = []
var _question: Question


func _init(
	logger: _Log,
	config_registry: _ConfigRegistry,
	hooks: _Hooks,
	reader: _Reader,
	bag: WgBagService,
	party: WgPartyService,
	maker: WgPokemonService,
	parent: Node
) -> void:
	log = logger
	_config = config_registry
	_reader = reader
	_bag = bag
	_party = party
	_maker = maker
	_online_list = _OnlineList.new(logger, reader, parent)
	hooks.add(&"story_term", &"wildgrass_mystery_gifts", _read_term)


func config() -> WgMysteryGiftsConfig:
	return _config.get_config(&"mystery_gifts") as WgMysteryGiftsConfig


## Opens the mystery gifts' menu (the `mystery_gift` screen) and waits until
## the player leaves it. Open already, nothing.
func open() -> void:
	if screens == null or screens.stack().any(_is_menu):
		return
	var menu := screens.open(&"mystery_gift")
	if menu != null and not menu.is_closed():
		await menu.closed


func _is_menu(screen: WgScreen) -> bool:
	return screen.screen_name == &"mystery_gift"


## True if gifts may come from outside the game: a `source`, or the config's
## `url`.
func is_online() -> bool:
	return _source() != null


## The game's own gifts, received or not, checked the first time.
func gifts() -> Array[WgMysteryGift]:
	var now := config()
	if _read_from != now:
		_read_from = now
		_gifts = _reader.read_list(now.gifts, "mystery_gifts")
	return _gifts.duplicate()


## The game's gift `id`; null if it has none.
func gift(id: StringName) -> WgMysteryGift:
	for found in gifts():
		if found.id == id:
			return found
	return null


## Gives the game's gift `id`, with a code or not: for a script.
func receive(id: StringName) -> WgMysteryGiftResult:
	var found := gift(id)
	if found == null:
		log.warn(CHANNEL, "the game has no gift '%s'" % id)
		return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.UNKNOWN)
	return take(found)


## Gives the gift `code` opens, a coroutine: one of the game's, asking
## nothing outside; else one of the list or the `source`. Capitals do not matter.
func receive_code(code: String) -> WgMysteryGiftResult:
	var cleaned := _Codes.clean(code)
	if cleaned.is_empty():
		return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.UNKNOWN)
	for found in gifts():
		if not found.code.is_empty() and found.code == fingerprint(found.id, cleaned):
			return take(found)
	var asked := _source()
	if asked == null:
		return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.UNKNOWN)
	return _take_found(await _ask(asked, asked.find_by_code.bind(cleaned)))


## The gifts of the list at `url`, or of `source`, that the player may take
## (`take()`), a coroutine: not received yet, without a code, none of the
## game's own. Null if there is neither, if there was no answer, or if the question was given up.
func online_gifts() -> Variant:
	var asked := _source()
	if asked == null:
		return null
	var question := await _ask(asked, asked.list_gifts)
	if not question.answer is Array:
		return null
	return _reader.read_list(question.answer, "the online list").filter(
		func(found: WgMysteryGift) -> bool:
			return found.code.is_empty() and not has_received(found.id) and gift(found.id) == null
	)


## Gives up the question asked to `source`, if any: whoever waits for it is
## answered at once, and an answer that comes later is ignored.
func cancel() -> void:
	if _question == null:
		return
	var given_up := _question
	_question = null
	_asked.cancel()
	given_up.finish(null, true)


## Gives `found`, whole or not at all, then saves the game. Refused, nothing
## changed: received already, or no room in the bag, in the party and the
## boxes.
func take(found: WgMysteryGift) -> WgMysteryGiftResult:
	if has_received(found.id):
		return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.ALREADY)
	for id in found.items:
		if _bag.room(id) < found.items[id]:
			return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.NO_BAG_ROOM)
	if _party.room() < found.pokemon.size():
		return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.NO_POKEMON_ROOM)
	# Every Pokémon made before anything is given.
	var made: Array[WgPokemon] = []
	for described in found.pokemon:
		var pokemon := _maker.make(described["species"], described["level"], described["options"])
		if pokemon == null:
			log.error(CHANNEL, "gift '%s': no %s to give" % [found.id, described["species"]])
			return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.FAILED)
		if described["egg"]:
			_maker.make_egg(pokemon)
		made.append(pokemon)
	# Written down first: a handler hearing of an item cannot take it again.
	var entry := _entry(found, made)
	_received.append(entry)
	if not _give(found, made):
		_received.erase(entry)
		log.error(CHANNEL, "gift '%s' refused as it was given: all of it taken back" % found.id)
		return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.FAILED)
	gift_received.emit(entry.duplicate(true))
	var result := WgMysteryGiftResult.of(WgMysteryGiftResult.Status.RECEIVED)
	result.gift = entry.duplicate(true)
	result.is_saved = autosave != null and autosave.write_now()
	return result


## True if the player received gift `id`, wherever it came from.
func has_received(id: StringName) -> bool:
	return _received.any(func(entry: Dictionary) -> bool: return entry["id"] == String(id))


## Every gift received, in the order received: `{id, title, pokemon, items}`,
## each Pokémon `{species, form, shiny, female, egg}`, each item `[id, count]`,
## as they were then. `title_in()` of `WgMysteryGift` gives the title's text.
func received() -> Array[Dictionary]:
	return _received.duplicate(true)


## The fingerprint a gift `gift_id` opened by `code` holds as its `code`.
func fingerprint(gift_id: StringName, code: String) -> String:
	return _Codes.fingerprint(gift_id, code)


## Everything, as a dictionary JSON can hold.
func state() -> Dictionary:
	return {"received": received()}


## The `mystery_gifts` part of a saved game: `state()`, or null, no part
## written, with nothing received.
func saved_state() -> Variant:
	return null if _received.is_empty() else state()


## Puts back what `state()` gave, a broken entry left out. A question asked is
## given up: its gift was for the game played before.
func restore(saved: Dictionary) -> void:
	reset()
	var listed: Variant = saved.get("received", [])
	for entry: Variant in listed if listed is Array else []:
		var kept: Dictionary = entry if entry is Dictionary else {}
		var id: Variant = kept.get("id")
		if id is String and not (id as String).is_empty() and not has_received(StringName(id)):
			_received.append(_restored(kept))


func reset() -> void:
	cancel()
	_received.clear()


## The game's source, else the list at the config's `url`; null if neither.
func _source() -> WgMysteryGiftSource:
	if source != null:
		return source
	if config().url.is_empty():
		return null
	_online_list.url = config().url
	_online_list.timeout = config().timeout
	return _online_list


## Asks `question_asked` of `from`, one question at a time: one asked before is
## given up.
func _ask(from: WgMysteryGiftSource, question_asked: Callable) -> Question:
	cancel()
	_asked = from
	var question := Question.new()
	_question = question
	_answer(question, question_asked)
	if not question.is_finished:
		await question.finished
	return question


## Finishes `question` with what `asked` answers, unless it was given up.
func _answer(question: Question, asked: Callable) -> void:
	var found: Variant = await asked.call()
	if question.is_finished:
		return
	_question = null
	question.finish(found)


## Gives the gift the source found by a code, checked as the game's are.
func _take_found(question: Question) -> WgMysteryGiftResult:
	if question.is_cancelled:
		return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.CANCELLED)
	var read := question.answer as WgMysteryGift if question.answer is WgMysteryGift else null
	if read == null:
		if not question.answer is Dictionary:
			return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.NO_ANSWER)
		if (question.answer as Dictionary).is_empty():
			return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.UNKNOWN)
		read = _reader.read(question.answer, "the source's gift")
	if read == null:
		return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.FAILED)
	if gift(read.id) != null:
		log.warn(CHANNEL, "the online gift '%s' left out: the game has its own" % read.id)
		return WgMysteryGiftResult.of(WgMysteryGiftResult.Status.UNKNOWN)
	return take(read)


## Gives every part of `found`; at the first one refused, takes back those
## given and answers false.
func _give(found: WgMysteryGift, made: Array[WgPokemon]) -> bool:
	var box := _party.boxes.current if _party.boxes != null else 0
	var given: Array[StringName] = []
	for id in found.items:
		if not _bag.add(id, found.items[id]):
			_take_back(found, given, [], box)
			return false
		given.append(id)
	var places: Array[Dictionary] = []
	for pokemon in made:
		var place := _party.receive(pokemon)
		if place["where"] == &"none":
			_take_back(found, given, places, box)
			return false
		places.append({"pokemon": pokemon, "box": place["box"]})
	return true


## Takes back what `_give()` gave; `box`: the current box before. What the
## Pokédex and the quests counted stays counted.
func _take_back(
	found: WgMysteryGift, given: Array[StringName], places: Array[Dictionary], box: int
) -> void:
	for id in given:
		_bag.take_back(id, found.items[id])
	for place in places:
		if place["box"] < 0:
			_party.remove(_party.all().find(place["pokemon"]))
			continue
		for slot in _party.boxes.size():
			if _party.boxes.at(place["box"], slot) == place["pokemon"]:
				_party.boxes.take(place["box"], slot)
				break
	if _party.boxes != null and _party.boxes.current != box:
		_party.boxes.current = box


## What is kept of a gift received: what its summary shows.
static func _entry(found: WgMysteryGift, made: Array[WgPokemon]) -> Dictionary:
	var pokemon := []
	for each in made:
		(
			pokemon
			. append(
				{
					"species": String(each.species),
					"form": each.form,
					"shiny": each.is_shiny(),
					"female": each.gender == WgPokemon.Gender.FEMALE,
					"egg": each.is_egg(),
				}
			)
		)
	var items := []
	for id in found.items:
		items.append([String(id), found.items[id]])
	return {"id": String(found.id), "title": found.title, "pokemon": pokemon, "items": items}


## An entry of `received()` read from a saved game.
static func _restored(saved: Dictionary) -> Dictionary:
	var pokemon := []
	var listed: Variant = saved.get("pokemon")
	for each: Variant in listed if listed is Array else []:
		if each is Dictionary:
			pokemon.append(_restored_pokemon(each))
	var items := []
	listed = saved.get("items")
	for each: Variant in listed if listed is Array else []:
		var pair: Array = each if each is Array else []
		if pair.size() == 2 and (pair[1] is float or pair[1] is int):
			items.append([str(pair[0]), int(pair[1])])
	var title: Variant = saved.get("title", "")
	return {
		"id": saved["id"],
		"title": title if title is Dictionary or title is String else "",
		"pokemon": pokemon,
		"items": items,
	}


static func _restored_pokemon(saved: Dictionary) -> Dictionary:
	var form: Variant = saved.get("form")
	return {
		"species": str(saved.get("species", "")),
		"form": int(form) if form is float or form is int else 0,
		"shiny": saved.get("shiny") == true,
		"female": saved.get("female") == true,
		"egg": saved.get("egg") == true,
	}


## `mystery_gift:<id>`: the gift was received.
func _read_term(read: Variant, term: String, _node: Node) -> Variant:
	if not term.begins_with("mystery_gift:"):
		return read
	return has_received(StringName(term.trim_prefix("mystery_gift:")))
