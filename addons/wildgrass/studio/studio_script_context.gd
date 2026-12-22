# gdlint: disable=max-public-methods
# Studio's script API: each public method is a command Studio's scripts call.
## Studio's words for events' scripts (feature 22): the names Studio's Ruby
## scripts call, doing what they do in Studio, on the engine's services. The
## developer writes each Studio script in GDScript with them (the importer
## translates none). The Studio layer's: a project uses it through the setting
## `wildgrass/events/script_context`; nothing of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_detection_words.gd"

# Studio's own spelling, which its scripts write: not CONSTANT_CASE.
# gdlint: disable=enum-element-name
## Studio's names of its variables and switches, as its scripts write
## them (`<module>::Var::TMP5`): `gv(Var.TMP5)` is `gv(30)`.
enum Var {
	Player_ID = 1,
	Pokedex_Seen = 2,
	Pokedex_Catch = 3,
	Boxes_Current = 4,
	EnteredNumber = 5,
	Max_Pokemon_Select = 6,
	Trainer_Battle_ID = 8,
	PAR_DatID = 9,
	TJN_Hour = 10,
	TJN_Min = 11,
	TJN_Sec = 12,
	TJN_WDay = 13,
	TJN_Week = 14,
	TJN_Month = 15,
	TJN_MDay = 16,
	TJN_Tone = 17,
	FM_N_Human = 18,
	FM_N_Pokem = 19,
	FM_N_Friend = 20,
	FM_Sel_Foll = 21,
	E_Dig_ID = 23,
	E_Dig_X = 24,
	E_Dig_Y = 25,
	TMP1 = 26,
	TMP2 = 27,
	TMP3 = 28,
	TMP4 = 29,
	TMP5 = 30,
	TrainerTransitionType = 31,
	MapTransitionID = 32,
	AI_LEVEL = 34,
	Second_Trainer_ID = 35,
	Allied_Trainer_ID = 36,
	Third_Trainer_ID = 37,
	Second_Allied_Trainer_ID = 38,
	CoinCase = 41,
	SootSack = 42,
	Party_Menu_Sel = 43,
	E_Return_ID = 47,
	E_Return_X = 48,
	E_Return_Y = 49,
	BT_Mode = 50,
	Current_Player_ID = 51,
	Contest_Coordinator1_ID = 52,
	Contest_Coordinator2_ID = 53,
	Contest_Coordinator3_ID = 54,
	Last_Contest_Final_Place = 55,
	Last_Contest_Final_Score = 56,
}
enum Sw {
	Gender = 1,
	CharaShadow = 2,
	ThroughEvent = 3,
	NoSurfContact = 4,
	EV_Acted = 5,
	TJN_RealTime = 7,
	TJN_NoTime = 8,
	SYS_Stored = 9,
	TJN_Enabled = 10,
	TJN_DayTime = 11,
	TJN_NightTime = 12,
	TJN_MorningTime = 13,
	TJN_SunsetTime = 14,
	WRP_Transition = 15,
	Nuzlocke_ENA = 16,
	EV_AccroBike = 17,
	FM_NoReset = 18,
	FM_Enabled = 19,
	Env_CanFly = 20,
	Env_CanDig = 21,
	Env_FM_REP = 22,
	EV_Bicycle = 23,
	EV_Strength = 24,
	MSG_Recalibrate = 25,
	MSG_ChoiceOnTop = 26,
	MSG_Ponctuation = 27,
	MSG_Noturn = 28,
	FollowMe_LetsGoMode = 29,
	BT_PhaseUpdate = 30,
	BT_Phase1 = 31,
	BT_Phase2 = 32,
	BT_Phase3 = 33,
	BT_Wild_Flee = 34,
	BT_Player_Flee = 35,
	BT_Defeat = 36,
	BT_Victory = 37,
	BT_Catch = 38,
	MixWeather = 39,
	BT_HardExp = 40,
	BT_NoEscape = 41,
	BT_NoExp = 42,
	BT_NoCatch = 43,
	BT_NO_MOVE_WHEN_DEFAULT = 44,
	BT_NO_BALL_ANIMATION = 45,
	BT_AUTHORIZE_DEFEAT_NUZLOCKE = 46,
	BT_Party_Menu_Reminder = 47,
	BT_AI_CAN_WIN = 48,
	DISABLE_BATTLEBACK_RESET = 49,
	BT_ScaledExp = 50,
	WATER_REFLECTION_DISABLED = 51,
	EV_Run = 52,
	EV_CanRun = 53,
	EV_TurnRapids = 54,
	EV_Flash = 55,
	WT_Rain = 56,
	WT_Sunset = 57,
	WT_Sandstorm = 58,
	WT_Snow = 59,
	WT_Fog = 60,
	Env_Detection = 75,
	CantLeaveBike = 76,
	OW_Poison = 77,
	Alola = 96,
	RuinsVictory = 97,
	FM_WasEnabled = 98,
	Pokedex_Nat = 99,
	Pokedex = 100,
}
# gdlint: enable=enum-element-name

const _StudioSystemTags := preload("res://addons/wildgrass/studio/studio_system_tags.gd")
const _StudioParty := preload("res://addons/wildgrass/studio/studio_party.gd")
const _StudioDaycare := preload("res://addons/wildgrass/studio/studio_daycare.gd")
const _StudioMap := preload("res://addons/wildgrass/studio/studio_map.gd")
const _StudioFollowMe := preload("res://addons/wildgrass/studio/studio_follow_me.gd")
const _StudioParticleWords := preload("res://addons/wildgrass/studio/studio_particle_words.gd")
const _StudioPokedex := preload("res://addons/wildgrass/studio/studio_pokedex.gd")
const _StudioWildBattle := preload("res://addons/wildgrass/studio/studio_wild_battle.gd")
const _StudioQuestWords := preload("res://addons/wildgrass/studio/studio_quest_words.gd")
const _StudioLightWords := preload("res://addons/wildgrass/studio/studio_light_words.gd")
const _StudioShopWords := preload("res://addons/wildgrass/studio/studio_shop_words.gd")
const _StudioUserData := preload("res://addons/wildgrass/studio/studio_user_data.gd")
const _StudioScene := preload("res://addons/wildgrass/studio/studio_scene.gd")
const _StudioGameSystem := preload("res://addons/wildgrass/studio/studio_game_system.gd")
## Studio's system tags by name, as its scripts write them
## (`<module>::SystemTags::TGrass` is `SystemTags.TGrass`).
const SystemTags := _StudioSystemTags.SystemTags  # gdlint: ignore=constant-name
## Studio's item messages (its text file 41), imported as keys.
const ITEM_TEXTS := 100041
## Its lines: an item given, a key item given, a TM given, an item found, a
## TM found, no room.
const ITEM_GIVEN := 0
const KEY_ITEM_GIVEN := 1
const TM_GIVEN := 3
const ITEM_FOUND := 4
const TM_FOUND := 6
const NO_ROOM := 7
## Studio's colors of an item's name and of the text after it.
const ITEM_COLOR := 11
## The placeholders of a line of Studio's, its own values: `{trname_0}`.
const STUDIO_VALUE := "\\{([a-z0-9_]+)\\}"

## The player, as Studio's scripts see it (`$game_player`).
var gp: _StudioCharacter:
	get:
		return _StudioCharacter.new(player, _events()) if player != null else null
## Studio's text variables (`PFM::Text`): `text.set_variable("[TEAM]", …)`.
var text: _StudioText:
	get:
		var events := _events()
		if not events.has_meta(&"studio_text"):
			events.set_meta(&"studio_text", _StudioText.new(events.texts))
		return events.get_meta(&"studio_text")

## The player as a trainer, as Studio's scripts name it (`$trainer`).
var game_trainer: _StudioTrainer:
	get:
		return _StudioTrainer.new(_events())
## The map's view, as Studio's scripts nudge it (`gm`, `$game_map`).
var gm: _StudioMap:
	get:
		return _StudioMap.new(_events())
## The bag, as Studio's scripts change and count it (`$bag`).
var bag: _StudioBag:
	get:
		return _StudioBag.new(_events().bag, _events().items, _events().story)
## The Pokédex, as Studio's scripts mark and switch it (`$pokedex`).
var pokedex: _StudioPokedex:
	get:
		return _StudioPokedex.new(_events().pokedex, _events().story)
## The wild encounters, as the reference's scripts fish and smash rocks
## and make Pokémon roam (`$wild_battle`, feature 31).
var wild_battle: _StudioWildBattle:
	get:
		return _StudioWildBattle.new(
			_events().encounters, player, _events(), pokemon_from_hash, call_battle_wild
		)
## The quests, by Studio's numbers (`$quests`, feature 7); null without
## them.
var quests: _StudioQuestWords:
	get:
		var found: WgQuestsService = _events().quests
		return _StudioQuestWords.new(found, _events().story, bag) if found != null else null
## The dynamic lights, as Studio's scripts call them (`dynamic_light`,
## `<module>::DynamicLight`, feature 40); null without them.
var dynamic_light: _StudioLightWords:
	get:
		var found: WgLightsService = _events().lights
		return _StudioLightWords.new(found) if found != null else null
## The shops, as Studio's scripts open and stock them (feature 34):
## `await shop.open_shop([&"potion"])`.
var shop: _StudioShopWords:
	get:
		return _StudioShopWords.new(self, _events(), _hash_options)
## The followers' line, as Studio's scripts turn it off and back.
var follow_me: _StudioFollowMe:
	get:
		return _StudioFollowMe.new(_events())
## The particles, as Studio's scripts show them on a character:
## `particles.add_particle(gp, :rock_climb)`.
var particles: _StudioParticleWords:
	get:
		return _StudioParticleWords.new(_events())
## The map's scene, as Studio's scripts reach into it (`$scene`):
## `scene.spriteset.sprite_picture(2).gif_done()`.
var scene: _StudioScene:
	get:
		return _StudioScene.new(_events())
## The game's system (`$game_system`): `game_system.windowskin_name`.
var game_system: _StudioGameSystem:
	get:
		return _StudioGameSystem.new(_events())
## The party, as Studio's scripts see it (`$actors`).
var actors: _StudioActors:
	get:
		return _StudioActors.new(party, _events().texts)
## The party's words, as Studio's scripts call them (`$pokemon_party`).
var pokemon_party: _StudioParty:
	get:
		return _StudioParty.new(party, _events().daytime, _events().moves, _events())
## The day care's words, as Studio's scripts call them (`$daycare`).
var daycare: _StudioDaycare:
	get:
		return _StudioDaycare.new(_events().daycare, _events().texts)
## What Studio's scripts keep for the game, in the story (`$user_data`):
## `user_data.value("elm_egg")`, `user_data.set_value("player_team.0", …)`.
var user_data: _StudioUserData:
	get:
		return _StudioUserData.new(_events())


## Switch `number` (`gs[number]`, `$game_switches[number]`).
func gs(number: int) -> bool:
	return flag(StringName("switch_%d" % number))


## `gs[number] = on`.
func set_gs(number: int, on: bool) -> void:
	set_flag(StringName("switch_%d" % number), on)


## Event `id` of the map (`ge(id)`), this event with none (`ge`), one by
## its alias; null if there is none.
func ge(id: Variant = 0) -> _StudioCharacter:
	return get_character(id)


## A character as Studio names it: -1 the player, 0 this event, else an
## event of the map; or by its alias, `[alias=name]` in its name (`:player`
## the player); null if there is none.
func get_character(id: Variant) -> _StudioCharacter:
	var number: Variant = _number_of(id) if id is String or id is StringName else id
	var found := character(number) if number is int else null
	return _StudioCharacter.new(found, _events()) if found != null else null


## The number of the event of the map shown whose alias is `alias`, the last
## with it, as the reference's; null if none has it.
func _number_of(alias: String) -> Variant:
	if alias == "player":
		return -1
	var events := _events()
	var number: Variant = null
	for event in events.events_of(events.maps.current) if events != null else []:
		if _StudioEvents.alias_of(event.title) == alias:
			number = event.event_id
	return number


## Turns local switch `letter` of event `event_id` (0: this one) of the map
## numbered `map_id` (0: the map the list started on) on or off.
func set_self_switch(on: bool, letter: String, event_id := 0, map_id := 0) -> void:
	var map := _map_named(map_id)
	if map_id == 0 or not map.is_empty():
		set_local(letter, on, event_id, map)


func set_ss(on: bool, letter: String, event_id := 0, map_id := 0) -> void:
	set_self_switch(on, letter, event_id, map_id)


## True if local switch `letter` of event `event_id` of the map numbered
## `map_id` is on (0: as `set_self_switch`).
func get_self_switch(letter: String, event_id := 0, map_id := 0) -> bool:
	var map := _map_named(map_id)
	return (map_id == 0 or not map.is_empty()) and local(letter, event_id, map)


func get_ss(letter: String, event_id := 0, map_id := 0) -> bool:
	return get_self_switch(letter, event_id, map_id)


## Studio's `pick_item`: an item found on the ground, its event gone for
## good unless `no_delete`.
func pick_item(id: Variant, count := 1, no_delete := false) -> void:
	add_item(id, no_delete, {"text_id": ITEM_FOUND, "count": count})


## Studio's `give_item`: an item given, its event staying; a key item's
## text its own. False if it did not fit.
func give_item(id: StringName, count := 1) -> bool:
	var item: WgItem = _item(id)
	var key_item := item != null and item.pocket == &"key_items"
	return add_item(
		id, true, {"text_id": KEY_ITEM_GIVEN if key_item else ITEM_GIVEN, "count": count}
	)


## Studio's `add_item` (`options`: `text_id` 4, `no_space_text_id` 7,
## `color` 11, `count` 1, as its keyword arguments): the bag too full, its
## text `no_space_text_id` said and nothing given; else the items in the
## bag (their jingle played), this event deleted for good unless
## `no_delete`, its text `text_id` said (a TM's or an HM's 3 or 6, with its
## move), an item of a pocket that reveals (a key item) shown while it is
## (`WgBagService.reveal()`). Said once the script ends, as the
## reference's; then the list waits 2 ticks. False if it did not fit.
func add_item(id: Variant, no_delete := false, options := {}) -> bool:
	var count := int(_option(options, "count", 1))
	var color := int(_option(options, "color", ITEM_COLOR))
	var item_id := bag.item_id(id)
	var item: WgItem = _item(item_id)
	var given := false
	if item == null:
		_unsupported("an item Studio's scripts name but the game has not")
	elif not bool(_events().bag.receive(item_id, count)):
		_say_item(int(_option(options, "no_space_text_id", NO_ROOM)), item, count, color, 0)
	else:
		var text_id := int(_option(options, "text_id", ITEM_FOUND))
		var move := _taught(item)
		if not move.is_empty():
			text_id = TM_GIVEN if text_id <= TM_GIVEN else TM_FOUND
		_say_item(text_id, item, count, color, 1, move, _events().bag.reveals(item_id))
		given = true
		if not no_delete:
			delete_this_event_forever()
	wait_after(2.0 / 60.0)
	return given


## Says line `text_id` of Studio's item messages, once the script ends, as
## the reference fills it: the player's name, the item's (its plural past
## one) in color `color` in slot `slot`, the move's, the count and a space;
## every other code nothing. Its own message: no speaker, the game's voice;
## `revealed`, the item shown while it is (`[reveal]`).
func _say_item(
	text_id: int, item: WgItem, count: int, color: int, slot: int, move := "", revealed := false
) -> void:
	var texts: WgTextsService = _events().texts
	if texts == null:
		_unsupported("messages (no texts)")
		return
	var key := "dialogs.%d.%d" % [ITEM_TEXTS, text_id]
	var line := str(texts.translate(key))
	if line == key:
		# Not imported: the engine's own words.
		line = "wg.item.no_room" if text_id == NO_ROOM else "wg.item.found"
		line = str(texts.translate(line)).replace("{item}", "{item2_%d}" % slot)
	var values := {
		"trname_0": game_trainer.name,
		"item2_%d" % slot: _item_said(item, count),
		"move_2": move,
		"count_1": "%d " % count,
	}
	var shade := _studio_color(color)
	for colored: String in ["item2_%d" % slot, "move_2"]:
		if shade != "":
			line = line.replace("{%s}" % colored, "[color=%s]{%s}[/color]" % [shade, colored])
	# Studio's other codes, as the reference cleans them: those the game has
	# no value for.
	for found in RegEx.create_from_string(STUDIO_VALUE).search_all(line):
		if (
			not values.has(found.get_string(1))
			and texts.value(StringName(found.get_string(1))) == null
		):
			values[found.get_string(1)] = ""
	say_after(("[reveal=%s]" % item.id if revealed else "") + line, {"values": values})


## The item `id`, or null (logged once by the items).
func _item(id: StringName) -> WgItem:
	var items: WgItemsService = _events().items
	return items.item(id) if items != null and not id.is_empty() else null


## The name of move `id`, as the game shows it.
func _move_name(id: StringName) -> String:
	var moves: WgMovesService = _events().moves
	var texts: WgTextsService = _events().texts
	var move: WgMove = moves.find(id) if moves != null else null
	return str(texts.label(move.name)) if move != null and texts != null else str(id)


## The name of item `id` (a symbol or Studio's number), as the game shows it
## (`GameData::Item[id].name`, a TM's without its move); "" if there is none.
func item_name(id: Variant) -> String:
	var found := _item(bag.item_id(id))
	return _item_said(found, 1) if found != null else ""


## The name of `count` of `item` (its plural past one), as the reference's
## messages say it: a TM's without its move, the bag's name ending with it
## ("TM01 Work Up"), the messages saying the move apart.
func _item_said(item: WgItem, count: int) -> String:
	var named := str(_events().texts.label(item.name_for(count)))
	var move := _taught(item)
	return named.trim_suffix(" " + move) if not move.is_empty() else named


## The name of the move TM `item` teaches; "" for another item.
func _taught(item: WgItem) -> String:
	if item.kind != &"tech" or not item.data.has("move"):
		return ""
	return _move_name(StringName(str(item.data["move"])))


## Studio's berry trees (its `Berries` module, feature 28), on the map
## shown: a tree is an event of it, `event_id` its number (0: this event).
## A tree of `berry` (a symbol or Studio's number) set at `stage` on event
## `event_id` of the map numbered `map_id` (`init_berry`).
func init_berry(map_id: int, event_id: int, berry: Variant, stage := 4) -> void:
	var events := _events()
	events.berries.set_tree(
		events.maps.map_of_number(map_id), "Event%d" % event_id, bag.item_id(berry), stage
	)


## True if a berry grows on event `event_id` (`here?`).
func berry_here(event_id := 0) -> bool:
	return _berry_stage(event_id) >= 0


## The stage of the tree on event `event_id`, 0 with none (`get_stage`).
func berry_stage(event_id := 0) -> int:
	return maxi(_berry_stage(event_id), 0)


## Studio's number of the berry on event `event_id`, 0 with none
## (`get_berry_id`).
func berry_number(event_id := 0) -> int:
	var found := _item(_berry_on(event_id)) if _berry_stage(event_id) >= 0 else null
	return int(found.data.get("number", 0)) if found != null else 0


## The short name of the berry on event `event_id` ("Oran"), as Studio's
## file 40 says it (`GameData::Text.get(40, get_berry_internal_id)`).
func berry_tag(event_id := 0) -> String:
	var found := _item(_berry_on(event_id)) if _berry_stage(event_id) >= 0 else null
	var berry: Variant = found.data.get("berry", {}) if found != null else {}
	var tag: Variant = (berry as Dictionary).get("tag", "") if berry is Dictionary else ""
	return _events().texts.label(str(tag)) if not str(tag).is_empty() else ""


## Takes the berries of the grown tree on event `event_id` into the bag:
## how many (`take`); 0 if none fit.
func take_berries(event_id := 0) -> int:
	var place := _berry_place(event_id)
	return maxi(_events().berries.take(place[0], place[1]), 0) if not place.is_empty() else 0


## Plants `berry` (a symbol or Studio's number) on event `event_id`
## (`plant`).
func plant_berry(event_id: int, berry: Variant) -> void:
	var place := _berry_place(event_id)
	if not place.is_empty():
		_events().berries.plant(place[0], place[1], bag.item_id(berry))


## Opens the bag on its berries to choose one to plant (`GamePlay::Bag.new(
## :berry)`): Studio's number of the berry chosen, -1 if none.
func choose_berry() -> int:
	var events := _events()
	var args := {"mode": &"plant"}
	var pockets: Array = (events.bag.config() as WgBagConfig).pockets.map(
		func(pocket: Dictionary) -> String: return str(pocket["id"])
	)
	if "berries" in pockets:
		args["pockets"] = [&"berries"]
	var screen := events.walkers.screens.open(&"bag", args) as WgBagScreen
	if screen == null:
		return -1
	if not screen.is_closed():
		await screen.closed
	var chosen := screen.result
	var found := _item(chosen) if not chosen.is_empty() else null
	return int(found.data.get("number", -1)) if found != null else -1


## [map id, place] of event `event_id`'s tree; empty without the event.
func _berry_place(event_id: int) -> Array:
	var event := character(event_id) as WgEvent
	if event == null:
		return []
	return [_events().maps.current_id, str(event.name)]


func _berry_stage(event_id: int) -> int:
	var place := _berry_place(event_id)
	return _events().berries.stage(place[0], place[1]) if not place.is_empty() else -1


func _berry_on(event_id: int) -> StringName:
	var place := _berry_place(event_id)
	return _events().berries.berry(place[0], place[1]) if not place.is_empty() else &""


## Removes this event for good.
func delete_this_event_forever() -> void:
	erase_forever()


## Removes event `event_id` for good; false if the map has none.
func delete_event_forever(event_id: int) -> bool:
	var event := character(event_id) as WgEvent
	if event == null:
		return false
	erase_forever(event)
	return true


func delete_event(event_id: int) -> bool:
	return delete_event_forever(event_id)


## This event's sheet animation (in a route's step, the character
## moving's), as a character's `animate_from_charset`.
func animate_from_charset(lines: Array, duration: int, options := {}) -> bool:
	var animated := _self_character()
	return animated.animate_from_charset(lines, duration, options) if animated != null else false


## The list waits, once this script ends, until character `event_id`'s sheet
## animation ends (Studio's numbers: 0 the player; none: this event); in a
## route's step, the character moving waits for its own.
func wait_charset_animation(event_id := -1) -> void:
	wait_for_sheet(_engine_number(event_id))


## The list waits, once this script ends, until character `event_id`'s
## route or path ends (Studio's numbers: 0 the player; none: this event).
func wait_event(event_id := -1) -> void:
	wait_for_moves(_engine_number(event_id))


func wait_character_move_completion(event_id := -1) -> void:
	wait_event(event_id)


func wait_for_player() -> void:
	wait_event(0)


## True if Studio's tile `tile_id` is the highest of a cell of the zone
## `width` by `height` from (`x`, `y`) of the map shown.
func detect_invalid_tile(x: int, y: int, width: int, height: int, tile_id: int) -> bool:
	return gm.has_tile(x, y, width, height, tile_id)


func attendre_joueur() -> void:
	wait_event(0)


func attendre_event(event_id := -1) -> void:
	wait_event(event_id)


func attendre_fin_deplacement_cet_event(event_id := -1) -> void:
	wait_event(event_id)


## This event finds its way (a character's `find_path`).
func find_path(options: Dictionary) -> void:
	var walking := _self_character()
	if walking != null:
		walking.find_path(options)


func stop_path() -> void:
	var walking := _self_character()
	if walking != null:
		walking.stop_path()


## This event (in a route's step, the character moving) put on cell
## (`x`, `y`) of its map, as a character's `moveto`.
func moveto(to_x: int, to_y: int) -> void:
	var moved := _self_character()
	if moved != null:
		moved.moveto(to_x, to_y)


## This event (in a route's step, the character moving) takes a step at
## random within the zone, as a character's `move_random_within_zone`.
func move_random_within_zone(lx: int, rx: int, ty: int, dy: int) -> void:
	var moved := _self_character()
	if moved != null:
		moved.move_random_within_zone(lx, rx, ty, dy)


## This event (in a route's step, the character moving) takes a step at
## random onto cells of system tag `tag` (`SystemTags.TGrass`), as a
## character's `move_random_within_systemtag`.
func move_random_within_systemtag(tag: int) -> void:
	var moved := _self_character()
	if moved != null:
		moved.move_random_within_systemtag(tag)


## Studio's emotion over character `char_id` (-1 the player, 0 this event):
## its particle `type` (`res://particles/<type>.tres`), `params`' `oy_offset`
## and `ox_offset` added to its offsets; then the list waits `wait` ticks.
## Ruby's keyword arguments come last: `emotion(:x, 70, oy_offset: 4)` has
## no `wait`. A character missing: reported, no wait, as Studio raises.
func emotion(type: Variant, char_id := 0, wait: Variant = 34, params: Variant = {}) -> void:
	if wait is Dictionary:
		params = wait
		wait = 34
	if character(char_id) == null:
		_unsupported("an emotion over character %d (none)" % char_id)
		return
	show_particle(char_id, StringName(str(type)), _StudioCharacter.particle_options(params))
	wait_after(float(wait) / 60.0)


## `emotion()` over each of `chars_id`.
func emotion_on_multiple_npc(
	type: Variant, chars_id: Array = [0], wait: Variant = 34, params: Variant = {}
) -> void:
	for char_id: Variant in chars_id:
		emotion(type, int(char_id), wait, params)


func emotion_on_multiple_pnj(
	type: Variant, chars_id: Array = [0], wait: Variant = 34, params: Variant = {}
) -> void:
	emotion_on_multiple_npc(type, chars_id, wait, params)


## This event, or in a route's step the character moving, as Studio's.
func _self_character() -> _StudioCharacter:
	var found: WgWalker = moving if moving != null else this
	return _StudioCharacter.new(found, _events()) if found != null else null


## Studio's number of a character (0 the player, -1 this event) as the
## engine's (`character()`).
static func _engine_number(event_id: int) -> int:
	return -1 if event_id == 0 else 0 if event_id < 0 else event_id


## The next messages written in font `id`, until `reset_message_font()`
## (`scene.message_window.apply_font()`).
func apply_message_font(id: int) -> void:
	scene.message_window.apply_font(id)


func reset_message_font() -> void:
	scene.message_window.reset_font()


## The next message asks `choices` (texts, one after another or as a list;
## `"19, 168 Morning"` is line 168 of Studio's file 19, as Studio reads it);
## the one taken, from 1, goes into variable `variable_id`. `cancel_type`:
## the choice cancelling takes, from 1; -1 or 0: not allowed.
func choice(variable_id: int, cancel_type: int, ...choices: Array) -> void:
	var listed: Array = choices[0] if choices.size() == 1 and choices[0] is Array else choices
	var shown := listed.map(func(text: Variant) -> String: return _studio_text(str(text)))
	next_message_asks(
		shown,
		func(answer: int) -> void: set_gv(variable_id, answer + 1),
		cancel_type - 1 if cancel_type > 0 else -1
	)
