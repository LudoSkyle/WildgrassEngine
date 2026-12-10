# gdlint: disable=max-public-methods
# Studio's script API: each public method is a command Studio's scripts call.
## Studio's words for events' scripts (feature 22): the names Studio's Ruby
## scripts call, doing what they do in Studio, on the engine's services. The
## developer writes each Studio script in GDScript with them (the importer
## translates none). The Studio layer's: a project uses it through the setting
## `wildgrass/events/script_context`; nothing of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_map_move_words.gd"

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

const _StudioCharacter := preload("res://addons/wildgrass/studio/studio_character.gd")
const _StudioSystemTags := preload("res://addons/wildgrass/studio/studio_system_tags.gd")
const _StudioText := preload("res://addons/wildgrass/studio/studio_text.gd")
const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")
const _StudioActors := preload("res://addons/wildgrass/studio/studio_actors.gd")
const _StudioParty := preload("res://addons/wildgrass/studio/studio_party.gd")
const _StudioMap := preload("res://addons/wildgrass/studio/studio_map.gd")
const _StudioFollowMe := preload("res://addons/wildgrass/studio/studio_follow_me.gd")
const _StudioTrainer := preload("res://addons/wildgrass/studio/studio_trainer.gd")
const _StudioBag := preload("res://addons/wildgrass/studio/studio_bag.gd")
const _StudioWildBattle := preload("res://addons/wildgrass/studio/studio_wild_battle.gd")
const _StudioQuestWords := preload("res://addons/wildgrass/studio/studio_quest_words.gd")
const _StudioShopWords := preload("res://addons/wildgrass/studio/studio_shop_words.gd")
const _StudioUserData := preload("res://addons/wildgrass/studio/studio_user_data.gd")
const _StudioScene := preload("res://addons/wildgrass/studio/studio_scene.gd")
const _StudioGameSystem := preload("res://addons/wildgrass/studio/studio_game_system.gd")
## Studio's system tags by name, as its scripts write them
## (`<module>::SystemTags::TGrass` is `SystemTags.TGrass`).
const SystemTags := _StudioSystemTags.SystemTags  # gdlint: ignore=constant-name
## Studio's common event shown as a trainer appears (a player seen in a band).
const APPEARANCE := 2
## Studio's order of the stats in a Pokémon's hash (`stats`, `bonus`).
const HASH_STATS: Array[StringName] = [
	&"hp", &"attack", &"defense", &"speed", &"special_attack", &"special_defense"
]
## Studio's order of the contest conditions in a Pokémon's hash.
const HASH_CONDITIONS: Array[StringName] = [
	&"cool", &"beautiful", &"cute", &"clever", &"tough", &"sheen"
]
## A Pokémon's hash's keys read as they are: Studio's key, the option's.
const HASH_OPTIONS: Dictionary[String, String] = {
	"given_name": "nickname",
	"captured_at": "caught_at",
	"captured_level": "caught_level",
	"trainer_name": "trainer_name",
	"trainer_id": "trainer_id",
	"gender": "gender",
	"nature": "nature",
	"item": "held_item",
	"ability": "ability",
	"loyalty": "friendship",
}
## A text naming a line of Studio's files, as Studio reads it: `19, 168 …`.
const TEXT_REFERENCE := "^([0-9]+),( |)([0-9]+)"
## Studio's names of the directions.
const NAMED_DIRECTIONS: Dictionary[StringName, int] = {
	&"down": 2, &"left": 4, &"right": 6, &"up": 8
}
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
## The wild encounters, as the reference's scripts fish and smash rocks
## (`$wild_battle`, feature 31).
var wild_battle: _StudioWildBattle:
	get:
		return _StudioWildBattle.new(_events().encounters, player)
## The quests, by Studio's numbers (`$quests`, feature 7); null without
## them.
var quests: _StudioQuestWords:
	get:
		var found: WgQuestsService = _events().quests
		return _StudioQuestWords.new(found) if found != null else null
## The shops, as Studio's scripts open and stock them (feature 34):
## `await shop.open_shop([&"potion"])`.
var shop: _StudioShopWords:
	get:
		return _StudioShopWords.new(self, _events(), _hash_options)
## The followers' line, as Studio's scripts turn it off and back.
var follow_me: _StudioFollowMe:
	get:
		return _StudioFollowMe.new(_events())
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
		return _StudioParty.new(party, _events().daytime)
## What Studio's scripts keep for the game, in the story (`$user_data`):
## `user_data.value("elm_egg")`, `user_data.set_value("player_team.0", …)`.
var user_data: _StudioUserData:
	get:
		return _StudioUserData.new(_events())
## Studio's temporary state (`$game_temp`): `temp_team`, the team the party
## screen last chose, each Pokémon as Studio's scripts see it.
var game_temp: Dictionary:
	get:
		var team := []
		for chosen: WgPokemon in party.chosen_team():
			team.append(_StudioPokemon.new(chosen, _events().texts))
		return {"temp_team": team}


## Variable `number` (`gv[number]`, `$game_variables[number]`): 0 if never set.
func gv(number: int) -> Variant:
	return value(StringName("variable_%d" % number))


## Opens the party screen as Studio's `call_party_menu` (feature 25): `:map`
## (or none) to choose a Pokémon, its index into variable `id_var` (-1:
## none); `:select` for a team of variable 6's count, `extend_data` the
## species that can't enter (ids or numbers), the team in `$game_temp`, -1
## into `id_var`; `:menu` as from the menu. Another party than the player's
## shows the player's; the other modes are not handled yet. Then two ticks'
## wait, as the reference.
func call_party_menu(
	id_var: Variant = 43, shown: Variant = null, mode: Variant = &"map", extend_data: Variant = null
) -> void:
	if shown != null and not shown is _StudioActors:
		_unsupported("the party screen showing another party than the player's")
	var asked := StringName(str(mode)) if mode != null else &"map"
	var chosen := -1
	match asked:
		&"map":
			chosen = await party.choose({"mode": &"choose"})
		&"menu":
			await party.choose({"mode": &"menu"})
		&"select":
			await party.choose(
				{"mode": &"team", "count": int(gv(6)), "excluded": _species_ids(extend_data)}
			)
		_:
			_unsupported("the party screen's mode %s" % asked)
	set_gv(int(id_var), chosen)
	wait_after(2.0 / 60.0)


## `listed` (species ids or Studio's numbers) as species ids.
func _species_ids(listed: Variant) -> Array[StringName]:
	var ids: Array[StringName] = []
	if not listed is Array:
		return ids
	var species: WgSpeciesService = _events().species
	for entry: Variant in listed:
		if entry is int and species != null:
			var found: WgSpecies = species.of_number(entry)
			if found != null:
				ids.append(found.id)
		else:
			ids.append(StringName(str(entry)))
	return ids


## `gv[number] = new_value`.
func set_gv(number: int, new_value: Variant) -> void:
	set_value(StringName("variable_%d" % number), new_value)


## Switch `number` (`gs[number]`, `$game_switches[number]`).
func gs(number: int) -> bool:
	return flag(StringName("switch_%d" % number))


## `gs[number] = on`.
func set_gs(number: int, on: bool) -> void:
	set_flag(StringName("switch_%d" % number), on)


## Event `id` of the map (`ge(id)`), this event with none (`ge`); null if
## there is none.
func ge(id := 0) -> _StudioCharacter:
	return get_character(id)


## A character as Studio names it: -1 the player, 0 this event, else an
## event of the map; null if there is none.
func get_character(id: int) -> _StudioCharacter:
	var found := character(id)
	return _StudioCharacter.new(found, _events()) if found != null else null


## True if event `event_id` of the map starts by calling common event
## `common`, past its comments and its switches and variables set, as the
## reference's `event_calling`: common event 3 asks so whether the nurse
## stands there (feature 33).
func event_calling(common: int, event_id: int) -> bool:
	var event := character(event_id) as WgEvent
	if event == null or event.page == null:
		return false
	for command in event.page.commands:
		if (
			command is WgEventComment
			or command is WgEventSetSwitches
			or command is WgEventSetVariables
		):
			continue
		return (
			command is WgEventCallCommon and (command as WgEventCallCommon).common_event == common
		)
	return false


## Turns local switch `letter` of event `event_id` (0: this one) of the map
## numbered `map_id` (0: the map the list started on) on or off.
func set_self_switch(on: bool, letter: String, event_id := 0, map_id := 0) -> void:
	var map := _map_named(map_id)
	if map_id == 0 or not map.is_empty():
		set_local(letter, on, event_id, map)


## True if local switch `letter` of event `event_id` of the map numbered
## `map_id` is on (0: as `set_self_switch`).
func get_self_switch(letter: String, event_id := 0, map_id := 0) -> bool:
	var map := _map_named(map_id)
	return (map_id == 0 or not map.is_empty()) and local(letter, event_id, map)


## True if this event sees the player within `reach` cells ahead, nothing
## between them (`player_spotted?`).
func player_spotted(reach: int) -> bool:
	return sees_player(reach)


## As `player_spotted`, for a trainer: never a player with no Pokémon able
## to fight, whom no battle could start (the reference's sees it again and
## again).
func trainer_spotted(reach: int) -> bool:
	return sees_player(reach, 0, null, true)


## True if this event sees the player within `reach` cells ahead, in a band
## `side` cells wide on each side; then Studio's appearance common event
## starts (`player_spotted_rect?`).
func player_spotted_rect(reach: int, side: int) -> bool:
	return _spotted_rect(reach, side, false)


func trainer_spotted_rect(reach: int, side: int) -> bool:
	return _spotted_rect(reach, side, true)


## `player_spotted_directional?(up: 3, down: 4…)`: the reach of this event's
## facing, else the others' in Studio's order, else 1.
func player_spotted_directional(reaches: Dictionary) -> bool:
	if this == null:
		return false
	var orders := {
		Vector2i.DOWN: [&"down", &"up", &"left", &"right"],
		Vector2i.UP: [&"up", &"down", &"left", &"right"],
		Vector2i.LEFT: [&"left", &"right", &"up", &"down"],
		Vector2i.RIGHT: [&"right", &"left", &"up", &"down"]
	}
	for key: StringName in orders.get(this.facing, []):
		if reaches.has(key) or reaches.has(String(key)):
			return sees_player(int(reaches.get(key, reaches.get(String(key)))))
	return sees_player(1)


## True if the player is on the line `direction` (`&"right"` or 6…) from
## this event, at most `reach` cells.
func detect_player(reach: int, direction: Variant) -> bool:
	var number: int = (
		NAMED_DIRECTIONS.get(StringName(direction), 8)
		if direction is String or direction is StringName
		else int(direction)
	)
	return player_in_line(reach, _StudioCharacter.DIRECTIONS.get(number, Vector2i.UP))


func detect_player_rect(across: int, along: int) -> bool:
	return player_in_rect(Vector2i(across, along))


func detect_player_circle(distance_squared: int) -> bool:
	return player_in_circle(distance_squared)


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
## move). Said once the script ends, as the reference's; then the list
## waits 2 ticks. False if it did not fit.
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
		var move := ""
		if item.kind == &"tech" and item.data.has("move"):
			text_id = TM_GIVEN if text_id <= TM_GIVEN else TM_FOUND
			move = _move_name(StringName(str(item.data["move"])))
		_say_item(text_id, item, count, color, 1, move)
		given = true
		if not no_delete:
			delete_this_event_forever()
	wait_after(2.0 / 60.0)
	return given


## Says line `text_id` of Studio's item messages, once the script ends, as
## the reference fills it: the player's name, the item's (its plural past
## one) in color `color` in slot `slot`, the move's, the count and a space;
## every other code nothing. Its own message: no speaker, the game's voice.
func _say_item(text_id: int, item: WgItem, count: int, color: int, slot: int, move := "") -> void:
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
		"item2_%d" % slot: str(texts.label(item.name_for(count))),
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
	say_after(line, {"values": values})


## Color `index` of Studio's palette, as the dialogue config has it
## (`#rrggbb`); "" without one.
func _studio_color(index: int) -> String:
	var dialogue: WgDialogueService = _events().dialogue
	var colors: Array = dialogue.config().colors if dialogue != null else []
	return "#" + str(colors[index]).trim_prefix("#") if index >= 0 and index < colors.size() else ""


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
## (`GameData::Item[id].name`); "" if there is none.
func item_name(id: Variant) -> String:
	var found := _item(bag.item_id(id))
	return _events().texts.label(found.name) if found != null else ""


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


## This event, or in a route's step the character moving, as Studio's.
## `player_spotted_rect`, `trainer_spotted_rect`: seen in the band, then
## Studio's appearance common event.
func _spotted_rect(reach: int, side: int, able_to_fight: bool) -> bool:
	var seen := sees_player(reach, side, null, able_to_fight)
	if seen:
		start_common(APPEARANCE)
	return seen


func _self_character() -> _StudioCharacter:
	var found: WgWalker = moving if moving != null else this
	return _StudioCharacter.new(found, _events()) if found != null else null


## Studio's number of a character (0 the player, -1 this event) as the
## engine's (`character()`).
static func _engine_number(event_id: int) -> int:
	return -1 if event_id == 0 else 0 if event_id < 0 else event_id


## Plays species `id`'s cry (`options`: `volume`, `tempo`, `form`, as Studio's
## keyword arguments).
func cry_pokemon(id: Variant, options := {}) -> void:
	var audio: WgAudioService = _events().audio
	if audio == null:
		return
	audio.cry(
		StringName(str(id)),
		int(_option(options, "form", 0)),
		float(_option(options, "volume", 100)) / 100.0
	)


## A keyword argument of Studio's, given as a String or a StringName key.
static func _option(options: Dictionary, key: String, default: Variant) -> Variant:
	return options.get(key, options.get(StringName(key), default))


## The engine's map Studio numbers `map_id`: empty for 0, or if the map
## config's numbers have none (logged).
func _map_named(map_id: int) -> StringName:
	if map_id == 0:
		return &""
	var named: StringName = _events().maps.map_of_number(map_id)
	if named.is_empty():
		_events().log.error(
			&"events", "no map numbered %d: give it in the map config's numbers" % map_id
		)
	return named


## A Pokémon made from Studio's hash (`PFM::Pokemon.generate_from_hash`):
## `id` (a symbol or a national number), `level`, `shiny`, `no_shiny`,
## `form`, and the keys the design lists; null if its species is unknown.
func pokemon_from_hash(hash: Dictionary) -> _StudioPokemon:
	var made := _make(
		_option(hash, "id", null), int(_option(hash, "level", 0)), _hash_options(hash)
	)
	return _StudioPokemon.new(made, _events().texts) if made != null else null


## Adds a Pokémon to the party: one given, else species `pokemon_or_id` at
## `level`, `shiny` true always, 0 never, n one chance in n (the maker's
## `shiny_rate`, one draw), false by the draws; a full party sends it to a
## box, the stored switch says so (`Wildgrass.party.receive`, feature 33).
## Null, logged, if it cannot be made or the party and the boxes are full.
func add_pokemon(pokemon_or_id: Variant, level := 5, shiny: Variant = false) -> _StudioPokemon:
	var given := _StudioPokemon.engine_of(pokemon_or_id)
	if given == null:
		var maker: WgPokemonService = _events().pokemon
		if level < 1 or maker == null or level > int(maker.level_limit):
			_events().log.error(&"events", "add_pokemon: level %d is out of bounds" % level)
			return null
		var options := {}
		if shiny is bool and shiny:
			options["shiny"] = true
		elif shiny is int and shiny == 0:
			options["shiny"] = false
		elif shiny is int and shiny > 0:
			options["shiny_rate"] = shiny
		given = _make(pokemon_or_id, level, options)
	if given == null or party == null or party.receive(given)["where"] == &"none":
		return null
	return _StudioPokemon.new(given, _events().texts)


## Adds the Pokémon Studio's hash describes (see `pokemon_from_hash`).
func add_specific_pokemon(hash: Dictionary) -> _StudioPokemon:
	var made := pokemon_from_hash(hash)
	return add_pokemon(made) if made != null else null


## Adds a Pokémon as `add_pokemon`, then asks its nickname on the naming
## screen, `letters` at most, its icon shown (feature 33).
func add_rename_pokemon(
	pokemon_or_id: Variant, level := 5, shiny: Variant = false, letters := 12
) -> _StudioPokemon:
	var added := add_pokemon(pokemon_or_id, level, shiny)
	if added == null:
		return null
	var events := _events()
	var pokemon := _StudioPokemon.engine_of(added)
	var screens: WgScreensService = events.walkers.screens if events.walkers != null else null
	if screens == null or str(screens.scene_path(&"naming")).is_empty():
		_unsupported("the naming screen (add_rename_pokemon)")
		return added
	var called := events.texts.label(pokemon.display_name())
	var screen := (
		screens.open(
			&"naming",
			{
				"max": letters,
				"name": called,
				"phrase": events.texts.label("wg.naming.nickname", {"pokemon": called}),
				"pokemon": pokemon
			}
		)
		as WgNamingScreen
	)
	if screen == null:
		return added
	if not screen.is_closed():
		await screen.closed
	if not screen.result.is_empty() and screen.result != called:
		pokemon.nickname = screen.result
	return added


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


## Line `line` of Studio's text file `file`, in the language shown: the key
## `dialogs.<file>.<line>` an imported game has, else Studio's text itself.
func ext_text(file: int, line: int) -> String:
	var texts: WgTextsService = _events().texts
	if texts == null:
		return ""
	var key := "dialogs.%d.%d" % [file, line]
	var shown := str(texts.label(key))
	return shown if shown != key else str(texts.label("{text:%d:%d}" % [file, line]))


## `text`, or the line of Studio's file it names (`"19, 168 …"`). Its
## colors (`\c[18]`) are left out: a script's own text has no palette
## (logged once).
func _studio_text(text: String) -> String:
	var found := RegEx.create_from_string(TEXT_REFERENCE).search(text)
	if found != null:
		return ext_text(found.get_string(1).to_int(), found.get_string(3).to_int())
	var plain := RegEx.create_from_string("\\\\[cC]\\[[0-9]+\\]").sub(text, "", true)
	if plain != text:
		_unsupported("Studio's colors in a script's text")
	return plain


## The engine's options from Studio's hash.
func _hash_options(hash: Dictionary) -> Dictionary:
	var options := {}
	for key: Variant in hash:
		var name := str(key)
		var value: Variant = hash[key]
		if value == null or name in ["id", "level"]:
			continue
		if HASH_OPTIONS.has(name):
			options[HASH_OPTIONS[name]] = value
			continue
		match name:
			"form":
				options["form"] = int(value)
			"shiny":
				if value:
					options["shiny"] = true
			"no_shiny":
				pass
			"captured_with", "ball":
				if name == "captured_with" or not _has_option(hash, "captured_with"):
					options["ball"] = value
			"stats", "bonus", "conditions":
				var order := HASH_CONDITIONS if name == "conditions" else HASH_STATS
				var by_name := {}
				for index in mini((value as Array).size() if value is Array else 0, order.size()):
					if value[index] != null:
						by_name[order[index]] = int(value[index])
				var option_names := {"stats": "ivs", "bonus": "evs", "conditions": "conditions"}
				var option: String = option_names[name]
				options[option] = by_name
			"moves":
				var moves := []
				for move: Variant in value as Array if value is Array else []:
					if move is StringName and not move in [&"__undef__", &"__remove__"]:
						moves.append(move)
					else:
						if move is StringName and move == &"__remove__":
							_unsupported("a move removed by a Pokémon's hash (__remove__)")
						moves.append(null)
				options["moves"] = moves
			_:
				_unsupported("the key '%s' of a Pokémon's hash" % name)
	if _has_option(hash, "no_shiny") and _option(hash, "no_shiny", false):
		options["shiny"] = false
	return options


## A Pokémon of species `id` (a symbol or a national number); null, logged,
## if there is no such species.
func _make(id: Variant, level: int, options: Dictionary) -> WgPokemon:
	var maker: WgPokemonService = _events().pokemon
	var species: WgSpeciesService = _events().species
	if maker == null or species == null:
		_unsupported("Pokémon (no party)")
		return null
	var found: WgSpecies = species.of_number(id) if id is int else species.find(StringName(str(id)))
	if found == null:
		_events().log.error(&"events", "no species '%s' to make" % id)
		return null
	return maker.make(found.id, level, options)


static func _has_option(options: Dictionary, key: String) -> bool:
	return options.has(key) or options.has(StringName(key))
