## The Studio layer: recognises a Pokémon Studio project and turns its files
## into the engine's settings and data, through the engine's public API only.
## Nothing of the engine depends on it.
class_name WgStudioService
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _StudioTexts := preload("res://addons/wildgrass/studio/studio_texts.gd")
const _StudioItems := preload("res://addons/wildgrass/studio/studio_items.gd")
const _StudioQuests := preload("res://addons/wildgrass/studio/studio_quests.gd")
const _StudioFollowerTalk := preload("res://addons/wildgrass/studio/studio_follower_talk.gd")
const _StudioBattleTexts := preload("res://addons/wildgrass/studio/studio_battle_texts.gd")
const _StudioPcTexts := preload("res://addons/wildgrass/studio/studio_pc_texts.gd")
const _StudioWorldMapTexts := preload("res://addons/wildgrass/studio/studio_world_map_texts.gd")
const _StudioSpecies := preload("res://addons/wildgrass/studio/studio_species.gd")
const _StudioEncounters := preload("res://addons/wildgrass/studio/studio_encounters.gd")
const _StudioZones := preload("res://addons/wildgrass/studio/studio_zones.gd")
const _StudioRibbons := preload("res://addons/wildgrass/studio/studio_ribbons.gd")
const _StudioTrainers := preload("res://addons/wildgrass/studio/studio_trainers.gd")
const _StudioData := preload("res://addons/wildgrass/studio/studio_data.gd")
const _StudioDaytime := preload("res://addons/wildgrass/studio/studio_daytime.gd")
const _StudioLookSource := preload("res://addons/wildgrass/studio/look/studio_look_source.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const _StudioKeys := preload("res://addons/wildgrass/studio/studio_keys.gd")
const _StudioCodes := preload("res://addons/wildgrass/studio/studio_codes.gd")
const _StudioTrainer := preload("res://addons/wildgrass/studio/studio_trainer.gd")
const _StudioBattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")
const _StudioBattleConfig := preload("res://addons/wildgrass/studio/studio_battle_config.gd")
const _StudioClock := preload("res://addons/wildgrass/studio/studio_clock.gd")

## Studio's words for events' scripts (feature 22).
const SCRIPT_CONTEXT := "res://addons/wildgrass/studio/studio_script_context.gd"
## What the game's battle scripts extend (feature 33, step 11).
const BATTLE_SCRIPT := "res://addons/wildgrass/studio/studio_battle_script.gd"
## The project setting turning the layer on: `auto` (when the project has
## `project.studio`), `on`, `off`.
const SETTING := "wildgrass/studio/enabled"
## The title's images, inside the graphics folder.
const TITLES := "titles/"
## Studio's player walks at RPG Maker's speed 3 and runs at speed 4 (cells a
## second: 60 × 2^speed / 128); a character's drawings change every
## `floor((18 - 2 × speed) / 1.5) + 1` frames of 60 a second, its walk at
## each speed as the cadence. Jumps stay the engine's; a jump lands in its
## `dust` particle. On the map, its X opens the menu (`_StudioKeys.MENU`,
## with Escape) and its B held runs.
const MOVEMENT := {
	"walk_pace": 3.75,
	"run_pace": 7.5,
	"landing_particle": "dust",
	"actions": {"menu": "menu", "run": "ui_cancel"},
	"cadence":
	[
		[0.9375, 60.0 / 11.0],
		[1.875, 6.0],
		[3.75, 60.0 / 9.0],
		[7.5, 60.0 / 7.0],
		[15.0, 10.0],
		[30.0, 12.0]
	],
}
## The reference's Pokédex: the list opening on the species seen, the
## menu's entry shown while its switch 100 is on.
const POKEDEX := {"seen_only": true, "condition": "switch_100"}
## Variable 9 names the terrain whose particles are read where the ground
## names none, before terrain 0's.
const PARTICLES := {"set_value": "variable_9", "set_format": "terrain_%d"}
## The reference's surfing (feature 36): its common events 9 and 10 start
## and end it, 26 climbs a waterfall, 28 crosses a whirlpool; walking into
## water starts it too while switch 4 is on; rapids turn the player while
## switch 54 is; a hole the player falls through runs 8, which takes it
## 35 cells down map 7, the reference's only holes. A bike is ridden
## where one may fly or dig out (switches 20 and 21, `MAP`); switches 23
## and 17 say the bike ridden, 76 the player held on it.
const RIDE := {
	"surf_event": 9,
	"land_event": 10,
	"water_events": {"waterfall": 26, "whirlpool": 28},
	"surf_on_bump": "switch_4",
	"current_turns": "switch_54",
	"hole_event": 8,
	"hole_warps": {"7": [7, 0, 35]},
	"bike_condition": "switch_20|switch_21",
	"bike_flags": {"bike": "switch_23", "acro_bike": "switch_17"},
	"held_flag": "switch_76",
}
## The reference's warps out of a map (feature 36): switch 20 where one
## flies out (outside), 21 where one digs out (inside); a warp from outside
## inside keeps the way back in variables 23 to 25.
const MAP := {
	"fly_flag": "switch_20",
	"dig_flag": "switch_21",
	"way_back_values": ["variable_23", "variable_24", "variable_25"],
}
## The reference's messages write 60 letters a second times their speed, 1
## to 3, the third at first.
const LETTERS_PER_SECOND := 60.0
const MESSAGE_SPEEDS: Array[float] = [1.0, 2.0, 3.0]
const MESSAGE_SPEED := 3
## Studio's options the engine shows otherwise: its one volume as the
## music's, the effects' and the cries' (feature 15); its screen's scale not
## at all, the window resized by hand (feature 10).
const OPTIONS_SHOWN_AS: Dictionary[String, Array] = {
	"volume": ["music_volume", "effects_volume", "cries_volume"], "screen_scale": []
}
## What Studio's paths cost through a cell of these system tags; others 10.
const PATH_COSTS: Dictionary[String, int] = {
	"road": 2, "sand": 4, "swamp_border": 20, "deep_swamp": 30, "mach_bike": 1000, "grass": 20
}
## The line of Studio's money, whose code says how each language groups its
## digits: `[VAR NUM7(0000,002C)]` a comma, `E07F` its fonts' narrow space.
const MONEY_LINE := "100011:9"
const GROUPS: Dictionary[String, String] = {"E07F": "\u202f"}
## The keys of the engine's words, and the Studio text line that says them.
## The others (a line with Studio's own variables, or none) are the game's.
const LABELS: Dictionary[String, String] = {
	"wg.yes": "100011:27",
	"wg.money.title": "100011:6",
	"wg.money.amount": MONEY_LINE,
	"wg.naming.hint": "9000:162",
	"wg.naming.phrase": "9000:163",
	"wg.naming.player": "100043:0",
	"wg.naming.nickname": "100043:5",
	"wg.box.name": "100016:1",
	"wg.trainer.boy": "9000:2",
	"wg.trainer.girl": "9000:3",
	"wg.no": "100011:28",
	"wg.cancel": "100022:7",
	"wg.menu.pokedex": "100014:1",
	"wg.pokedex.weight": "9000:70",
	"wg.pokedex.height": "9000:71",
	"wg.pokedex.button_infos": "9000:6",
	"wg.pokedex.button_list": "9000:8",
	"wg.pokedex.button_quit": "9000:9",
	"wg.pokedex.button_habitat": "9000:10",
	"wg.pokedex.button_forms": "9000:11",
	"wg.pokedex.button_cry": "9000:12",
	"wg.pokedex.button_back": "9000:13",
	"wg.pokedex.number": "100050:6",
	"wg.pokedex.seen": "9000:20",
	"wg.pokedex.caught": "9000:21",
	"wg.menu.bag": "100014:2",
	"wg.menu.save": "100014:4",
	"wg.menu.options": "100014:5",
	"wg.menu.exit": "9000:26",
	"wg.title.play": "100032:77",
	"wg.title.options": "100014:5",
	"wg.title.quit": "9000:26",
	"wg.title.prompt": "100032:113",
	"wg.slots.new_game": "9000:0",
	"wg.slots.continue": "100025:0",
	"wg.slots.erase": "9000:22",
	"wg.slots.options": "100014:5",
	"wg.save.question": "100026:15",
	"wg.save.failed": "100026:19",
	"wg.quests.started": "9000:147",
	"wg.quests.finished": "9000:148",
	"wg.quests.failed": "9000:149",
	"wg.bag.use": "100022:0",
	"wg.bag.out_of_sight": "100020:52",
	"wg.bag.two_foes": "100020:50",
	"wg.bag.not_focused": "100020:53",
	"wg.battle.already_chosen": "100020:83",
	"wg.bag.give": "100022:3",
	"wg.bag.toss": "100022:1",
	"wg.bag.sort": "100022:79",
	"wg.bag.by_name": "100022:81",
	"wg.bag.by_number": "100022:84",
	"wg.bag.sorted_by_name": "100022:69",
	"wg.bag.sorted_by_number": "100022:86",
	"wg.bag.register": "100022:2",
	"wg.bag.unregister": "100022:14",
	"wg.bag.favourite": "9000:151",
	"wg.bag.favourites_first": "9000:151",
	"wg.bag.no_item": "100012:0",
	"wg.bag.search": "100033:130",
	"wg.bag.searching": "9000:160",
	"wg.bag.key_action": "9000:152",
	"wg.bag.key_give": "9000:157",
	"wg.bag.key_use": "9000:159",
	"wg.bag.key_plant": "9000:156",
	"wg.bag.key_sell": "9000:155",
	"wg.berries.damp": "100038:7",
	"wg.berries.dry": "100038:8",
	"wg.berries.watered": "100038:9",
	"wg.bag.key_info": "9000:153",
	"wg.bag.key_sort": "9000:154",
	"wg.bag.key_quit": "9000:115",
	"wg.bag.key_cancel": "9000:17",
	"wg.options.text_speed": "100042:3",
	"wg.options.text_speed_help": "100042:7",
	"wg.options.slow": "100042:4",
	"wg.options.normal": "100042:5",
	"wg.options.fast": "100042:6",
	"wg.options.message_frame": "9000:165",
	"wg.options.message_frame_help": "9000:166",
	"wg.options.volume": "9000:29",
	"wg.options.volume_help": "9000:30",
	"wg.options.language": "9000:167",
	"wg.options.language_help": "9000:168",
	"wg.options.key_quit": "9000:115",
	"wg.card.started_word": "100034:14",
	"wg.card.id_word": "100034:2",
	"wg.card.time_separator": "100025:6",
	"wg.card.key_quit": "9000:115",
	"wg.options.auto_run": "100042:66",
	"wg.options.auto_run_help": "100042:67",
	"wg.options.on": "100042:9",
	"wg.options.off": "100042:10",
	"wg.options.battle_style": "100042:12",
	"wg.options.switch": "100042:13",
	"wg.options.set": "100042:14",
	"wg.options.battle_style_help": "100042:15",
	"wg.menu.pokemon": "100014:0",
	"wg.party.selected": "100023:30",
	"wg.party.summary": "100023:4",
	"wg.party.switch": "100020:25",
	"wg.party.in_battle": "100020:32",
	"wg.party.no_energy": "100020:33",
	"wg.party.egg_cannot_battle": "100020:34",
	"wg.party.move": "100023:8",
	"wg.party.give": "100023:146",
	"wg.party.take": "100023:147",
	"wg.party.move_which": "100023:19",
	"wg.party.move_item_which": "100023:20",
	"wg.party.move_where": "100023:21",
	"wg.party.move_item_where": "100023:22",
	"wg.party.given": "100022:90",
	"wg.party.swapped_item": "100022:91",
	"wg.party.taken": "100023:78",
	"wg.party.egg_holds_nothing": "100033:99",
	"wg.pokemon.egg": "100000:0",
	"wg.summary.name": "100027:2",
	"wg.summary.dex_number": "100027:0",
	"wg.summary.level": "100027:29",
	"wg.summary.type": "100027:3",
	"wg.summary.trainer": "100027:8",
	"wg.summary.trainer_id": "100027:9",
	"wg.summary.experience": "100027:10",
	"wg.summary.to_next": "100027:12",
	"wg.summary.item": "100023:7",
	"wg.summary.no_item": "100012:0",
	"wg.summary.met": "100028:25",
	"wg.summary.nature": "100028:0",
	"wg.summary.hp": "100027:15",
	"wg.summary.attack": "100027:18",
	"wg.summary.defense": "100027:20",
	"wg.summary.special_attack": "100027:22",
	"wg.summary.special_defense": "100027:24",
	"wg.summary.speed": "100027:26",
	"wg.summary.ability": "100033:142",
	"wg.summary.pp": "100027:32",
	"wg.summary.category": "100027:36",
	"wg.summary.power": "100027:37",
	"wg.summary.accuracy": "100027:39",
	"wg.summary.none": "100011:12",
	"wg.summary.egg_long": "100028:87",
	"wg.summary.egg_far": "100028:86",
	"wg.summary.egg_close": "100028:85",
	"wg.summary.egg_soon": "100028:84",
	"wg.summary.button_next": "9000:112",
	"wg.summary.button_moves": "9000:113",
	"wg.summary.button_stats": "9000:114",
	"wg.summary.button_quit": "9000:115",
	"wg.summary.button_memo": "9000:116",
	"wg.summary.button_select": "9000:117",
	"wg.summary.button_switch": "9000:118",
	"wg.summary.button_confirm": "9000:119",
	"wg.summary.button_cancel": "9000:13",
	"wg.summary.button_contest": "9000:169",
	"wg.summary.button_ribbons": "9000:170",
	"wg.summary.button_title": "9000:171",
	"wg.summary.cool": "100032:129",
	"wg.summary.beautiful": "100032:130",
	"wg.summary.cute": "100032:131",
	"wg.summary.clever": "100032:132",
	"wg.summary.tough": "100032:133",
	"wg.summary.sheen": "100027:66",
	"wg.summary.condition": "100027:65",
	"wg.summary.appeal": "100027:61",
	"wg.summary.jam": "100027:62",
	"wg.summary.no_ribbons": "100074:52",
	"wg.summary.title": "100074:53",
	"wg.summary.no_title": "100074:54",
	"wg.party.choose": "100023:17",
	"wg.party.key_info": "9000:14",
	"wg.party.key_move": "9000:15",
	"wg.party.key_move_item": "9000:16",
	"wg.party.key_cancel": "9000:17",
	"wg.party.key_confirm": "9000:25",
	"wg.bag.no_effect": "100022:108",
	"wg.bag.used": "100022:46",
	"wg.bag.not_now": "100022:43",
	"wg.bag.no_pokemon": "100022:119",
	"wg.party.use_on": "100023:24",
	"wg.party.able": "100022:140",
	"wg.party.unable": "100022:141",
	"wg.party.apt": "100022:143",
	"wg.party.not_apt": "100022:144",
	"wg.party.learned": "100022:142",
	"wg.party.use": "100023:209",
	"wg.party.which_move_pp": "100023:34",
	"wg.party.which_move_pp_up": "100023:35",
	"wg.use.hp": "100022:109",
	"wg.use.cured_poison": "100022:110",
	"wg.use.cured_paralysis": "100022:111",
	"wg.use.cured_burn": "100022:112",
	"wg.use.cured_freeze": "100022:113",
	"wg.use.woke_up": "100022:120",
	"wg.use.pp": "100022:114",
	"wg.use.pp_up": "100022:117",
	"wg.use.how_many": "100022:198",
	"wg.use.ev_up": "100022:118",
	"wg.use.ev_down": "100022:136",
	"wg.use.nature": "100053:168",
	"wg.party.give_to": "100023:23",
	"wg.party.select": "100023:0",
	"wg.party.enter": "100023:140",
	"wg.party.withdraw": "100023:141",
	"wg.party.validate": "9000:25",
	"wg.party.not_entered": "100023:153",
	"wg.party.banned": "100023:154",
	"wg.party.rank_first": "100023:155",
	"wg.party.rank_second": "100023:156",
	"wg.party.rank_third": "100023:157",
	"wg.party.rank_fourth": "100023:158",
	"wg.party.rank_fifth": "100023:159",
	"wg.party.rank_sixth": "100023:160",
	"wg.party.needs_one": "100023:110",
	"wg.party.needs_two": "100023:111",
	"wg.party.needs_three": "100023:112",
	"wg.party.needs_four": "100023:113",
	"wg.party.needs_five": "100023:114",
	"wg.party.needs_six": "100023:115",
	"wg.party.no_more_one": "100023:116",
	"wg.party.no_more_two": "100023:117",
	"wg.party.no_more_three": "100023:118",
	"wg.party.no_more_four": "100023:119",
	"wg.party.no_more_five": "100023:120",
	"wg.party.grew": "100022:128",
	"wg.party.grew_by_experience": "100018:62",
	"wg.level_up.hp": "100022:121",
	"wg.level_up.attack": "100022:122",
	"wg.level_up.defense": "100022:123",
	"wg.level_up.special_attack": "100022:124",
	"wg.level_up.special_defense": "100022:125",
	"wg.level_up.speed": "100022:126",
	"wg.teach.learned": "100022:106",
	"wg.teach.wants": "100022:99",
	"wg.teach.which": "100022:100",
	"wg.teach.forget": "100011:313",
	"wg.teach.forgot": "100022:101",
	"wg.teach.give_up": "100022:102",
	"wg.teach.did_not": "100022:103",
	"wg.teach.new": "9004:1",
	"wg.wild.appeared": "100018:1",
	"wg.wild.appeared.two": "100073:2",
	"wg.wild.appeared.three": "100073:3",
	"wg.repel.linger": "100022:47",
	"wg.repel.off": "100039:0",
	"wg.repel.again": "100039:1",
	"wg.evolution.evolving": "100031:0",
	"wg.evolution.stopped": "100031:1",
	"wg.evolution.evolved": "100031:2",
	"wg.shop.held": "100011:17",
	"wg.shop.in_stock": "9003:0",
	"wg.shop.no_money": "100011:24",
	"wg.shop.full": "100011:31",
	"wg.shop.one": "100011:94",
	"wg.shop.tm": "100011:35",
	"wg.shop.how_many": "100011:23",
	"wg.shop.confirm": "100011:25",
	"wg.shop.thanks": "100011:29",
	"wg.shop.bonus": "100011:32",
	"wg.shop.sell_how_many": "100022:170",
	"wg.shop.sell_confirm": "100022:171",
	"wg.shop.sold": "100022:172",
	"wg.shop.cannot_sell": "100022:174",
	"wg.shop.no_room": "100055:16",
}
## The engine's placeholders that Studio's `[VAR …]` codes of a label's line
## say; every other code of the line says nothing, as Studio's text parser
## leaves it out.
const LABEL_VALUES: Dictionary[String, Dictionary] = {
	"wg.pokedex.number": {"NUM3(0000)": "number"},
	"wg.money.amount": {"NUM7(0000)": "money"},
	"wg.party.selected": {"PKNICK(0000)": "pokemon"},
	"wg.party.in_battle": {"PKNICK(0001)": "pokemon"},
	"wg.party.no_energy": {"PKNICK(0001)": "pokemon"},
	"wg.party.given": {"ITEM2(0000)": "item"},
	"wg.use.hp": {"PKNICK(0000)": "pokemon", "NUM3(0001)": "count"},
	"wg.use.cured_poison": {"PKNICK(0000)": "pokemon"},
	"wg.use.cured_paralysis": {"PKNICK(0000)": "pokemon"},
	"wg.use.cured_burn": {"PKNICK(0000)": "pokemon"},
	"wg.use.cured_freeze": {"PKNICK(0000)": "pokemon"},
	"wg.use.woke_up": {"PKNICK(0000)": "pokemon"},
	"wg.use.pp_up": {"MOVE(0000)": "move"},
	"wg.use.how_many": {"ITEM2(0000)": "item"},
	"wg.use.ev_up": {"PKNICK(0000)": "pokemon", "EVSTAT(0001)": "stat"},
	"wg.use.ev_down": {"PKNICK(0000)": "pokemon", "EVSTAT(0001)": "stat"},
	"wg.use.nature": {"PKNICK(0000)": "pokemon", "ITEM2(0000)": "item"},
	"wg.party.swapped_item": {"ITEM2(0000)": "item", "ITEM2(0001)": "item2"},
	"wg.party.taken": {"PKNICK(0000)": "pokemon", "ITEM2(0001)": "item"},
	"wg.party.grew": {"PKNICK(0000)": "pokemon", "NUM3(0001)": "level"},
	"wg.party.grew_by_experience": {"010C(0000)": "pokemon", "NUM3(0001)": "level"},
	"wg.teach.learned": {"PKNICK(0000)": "pokemon", "MOVE(0001)": "move"},
	"wg.teach.wants": {"PKNICK(0000)": "pokemon", "MOVE(0001)": "move"},
	"wg.teach.forget": {"MOVE(0000)": "move"},
	"wg.teach.forgot": {"PKNICK(0000)": "pokemon", "MOVE(0001)": "old", "MOVE(0002)": "move"},
	"wg.teach.give_up": {"MOVE(0001)": "move"},
	"wg.teach.did_not": {"PKNICK(0000)": "pokemon", "MOVE(0001)": "move"},
	"wg.wild.appeared": {"PKNAME(0000)": "name"},
	"wg.wild.appeared.two": {"PKNAME(0000)": "name", "PKNAME(0001)": "other"},
	"wg.wild.appeared.three":
	{"PKNAME(0000)": "name", "PKNAME(0001)": "other", "PKNAME(0002)": "third"},
	"wg.battle.already_chosen": {"PKNICK(0001)": "pokemon"},
	"wg.naming.nickname": {"PKNAME(0000)": "pokemon"},
	"wg.bag.used": {"TRNAME(0000)": "player", "ITEM2(0001)": "item"},
	"wg.bag.not_now": {"TRNAME(0000)": "player"},
	"wg.evolution.evolving": {"PKNICK(0000)": "pokemon"},
	"wg.evolution.stopped": {"PKNICK(0000)": "pokemon"},
	"wg.evolution.evolved": {"PKNICK(0000)": "pokemon", "PKNAME(0001)": "species"},
	"wg.shop.one": {"NUM2(0001)": "count", "ITEM2(0000)": "item", "NUM7(0002)": "money"},
	"wg.shop.confirm": {"NUM2(0001)": "count", "ITEM2(0000)": "item", "NUM7(0002)": "money"},
	"wg.shop.tm": {"NUM3(0000)": "number", "MOVE(0001)": "move", "NUM7(0002)": "money"},
	"wg.shop.how_many": {"ITEM2(0000)": "item"},
	"wg.shop.sell_how_many": {"ITEM2(0000)": "item"},
	"wg.shop.sell_confirm": {"NUM7(0000)": "money"},
	"wg.shop.sold": {"ITEM2(0000)": "item", "NUM7(0001)": "money"},
	"wg.shop.cannot_sell": {"ITEM2(0000)": "item"},
	"wg.summary.met":
	{
		"NUM2(0000)": "year",
		"NUM2(0001)": "month",
		"NUM2(0002)": "day",
		"NUM3(0003)": "level",
		"0105(0004)": "zone"
	},
}
## The labels whose line names a word between two color codes: that word
## is the placeholder given (the nature sentence's nature's name).
const LABEL_WORDS: Dictionary[String, String] = {"wg.summary.nature": "nature"}
## The labels shown as Studio breaks them: a line break before a word and
## its colon that follow a number or a full stop (the memo's `Provenance :`).
const LABEL_BREAKS: Array[String] = ["wg.summary.met"]
## The labels whose plural branches say their singular, their `.wild` and
## `.foe` lines too: the player is one (feature 33's "{player} used
## {item}.", a plural in French); a held item is one (Quick Claw's and
## White Herb's words, step 6fc); the trainer is one (step 7; two at step
## 8); one item bought at a time, one refused (feature 34).
const LABEL_SINGULAR: Array[String] = [
	"wg.shop.one",
	"wg.shop.cannot_sell",
	"wg.battle.item.used",
	"wg.battle.quick_claw",
	"wg.battle.white_herb",
	"wg.battle.restored_with_item",
	"wg.battle.mega.reacting",
	"wg.battle.trainer.challenge",
	"wg.battle.trainer.sent_out",
	"wg.battle.trainer.sent_out.two",
	"wg.battle.trainer.withdrew",
	"wg.battle.trainer.switch_offer",
]
## The labels whose line's last number is the placeholder given: a box's
## name, Studio's second box ("Box 2", "ボックス２") said for any number.
const LABEL_NUMBERS: Dictionary[String, String] = {"wg.box.name": "number"}
## The labels whose line writes numbers as `printf` does (`%.2f`): a line
## ending in its unit (any case) takes the metric placeholder, another the
## imperial ones in order, as the reference tells them; the engine writes
## them.
const LABEL_FORMATS: Dictionary[String, Array] = {
	"wg.pokedex.weight": ["kg", "weight", "pounds"],
	"wg.pokedex.height": ["m", "height", "feet", "inches"]
}
## The labels whose line the placeholder given follows, as the reference
## writes the number after it: "In Bag: 3", "In stock : 2".
const LABEL_COUNTS: Dictionary[String, String] = {
	"wg.shop.held": "count", "wg.shop.in_stock": "count"
}
## The labels whose line says French's "de" before the item's name
## (`[VAR 1408(0000)]`): "d’" before a vowel, as `{vowel}` tells.
const LABEL_ARTICLES: Array[String] = ["wg.shop.how_many", "wg.shop.sell_how_many"]
## What a label of `LABEL_ARTICLES` says for its article code.
const ARTICLE := "{vowel?d’|de }"

@warning_ignore("shadowed_global_identifier") var log: _Log
## Studio's text files.
var texts: _StudioTexts
## True once installed.
var installed := false

var _paths: _Paths
var _config: _ConfigRegistry
var _hooks: _Hooks
var _texts: _Texts
var _items: _StudioItems
var _quests: _StudioQuests
var _species: _StudioSpecies
var _encounters: _StudioEncounters
var _zones: _StudioZones
var _ribbons: _StudioRibbons
var _trainers: _StudioTrainers
## Studio config file -> its data, read once.
var _files: Dictionary[String, Dictionary] = {}
var _translations: Array[Translation] = []
## True once the layer named Studio's script context in the settings.
var _named_context := false
## The keys `install` added to Godot's input map, for `uninstall`.
var _keys_done := {}
## The story whose gender switch the trainer holds, while installed.
var _gender_story: WeakRef
## The player's picture in battle, the `battle_player_picture` hook's.
var _battle_player: _StudioBattlePlayer
var _follower_talk: _StudioFollowerTalk
var _clock: _StudioClock

## The battles' placeholders (feature 33).
var _battle_values: Dictionary[String, Dictionary] = _StudioBattleTexts.values()
## Studio's `%<name>s`, and a number's `%<count>d`.
var _placeholders := RegEx.create_from_string("%<(\\w+)>[sd]")
## Studio's text codes: `[VAR PKNICK(0000)]`.
var _codes := RegEx.create_from_string("\\[VAR ([^\\]]+)\\]")
## The separator a number's code gives: `NUM7(0000,002C)`.
var _group := RegEx.create_from_string("\\[VAR NUM\\d\\(\\d+,([0-9A-Fa-f]{4})\\)\\]")
## A code's name and first value: `NUM7(0001,002C)` read as `NUM7(0001)`.
var _short_code := RegEx.create_from_string("^([^(]+\\([^,)]*)")
## A word between two color codes, whatever its letters.
var _colored := RegEx.create_from_string(
	"\\[VAR COLOR\\(\\d+\\)\\][^\\[]+\\[VAR COLOR\\(\\d+\\)\\]"
)
## The last number of a line, its digits ASCII or fullwidth.
var _last_number := RegEx.create_from_string("[0-9０-９]+(?!.*[0-9０-９])")
## A number written as `printf` writes it: `%d`, `%.2f`.
var _printf := RegEx.create_from_string("%[-+ 0#]*[0-9]*(?:\\.[0-9]+)?[dfi]")
## French's article before a name: `[VAR 1408(0000)]`.
var _article := RegEx.create_from_string("\\[VAR 1408\\([^)]*\\)\\]")
## A number or a full stop, then spaces before a word and its colon.
var _breaks := RegEx.create_from_string("([\\d.}])\\s+(?=[^\\s:]+ ?:)")


func _init(
	paths: _Paths, logger: _Log, config_registry: _ConfigRegistry, hook_registry: _Hooks
) -> void:
	_paths = paths
	log = logger
	_config = config_registry
	_hooks = hook_registry
	texts = _StudioTexts.new(paths, logger, config_registry)
	_items = _StudioItems.new(paths, logger)
	_quests = _StudioQuests.new(paths, logger)
	_species = _StudioSpecies.new(paths, logger)
	_encounters = _StudioEncounters.new(paths, logger)
	_zones = _StudioZones.new(paths, logger)
	_ribbons = _StudioRibbons.new(paths, texts.says)
	_trainers = _StudioTrainers.new(paths, logger)


## True when the project is a Studio project, as the setting says.
func is_project() -> bool:
	match str(ProjectSettings.get_setting(SETTING, "auto")):
		"on":
			return true
		"off":
			return false
	return FileAccess.file_exists(_paths.resolve(&"studio", "project.studio"))


## The `path_cost` filter hook: what Studio's paths cost through a cell, by
## its system tag (its tile data `system_tag`), as the reference weighs
## them; others the engine's.
func path_cost(cost: int, cell: Vector2i, walker: WgWalker) -> int:
	if walker == null or walker.walkers == null:
		return cost
	var tag: Variant = walker.walkers.tiles.data(cell, &"system_tag")
	return PATH_COSTS.get(str(tag), cost) if tag != null else cost


## Plugs the project into the engine's `services`: its configs as sources,
## its texts, its items, pockets, quests, species, types, moves, abilities,
## natures, ribbons, Pokédexes, wild groups and zones, its words for events'
## scripts; its gender switch is the trainer's gender; its clock's switches
## and variables are the day and night's (`studio_clock.gd`). Done once.
func install(services: WgServices) -> void:
	if installed:
		return
	installed = true
	var engine_texts := services.texts
	_texts = engine_texts
	name_script_context()
	_config.add_source(&"display", _display)
	_config.add_source(&"language", _language)
	_config.add_source(&"save", _save)
	_config.add_source(&"options", _options)
	_config.add_source(
		&"dialogue", func() -> Dictionary: return {"letters_per_second": LETTERS_PER_SECOND}
	)
	_config.add_source(&"bag", _bag)
	_config.add_source(&"boxes", _boxes)
	_config.add_source(&"title", _title)
	_config.add_source(&"pokemon", _pokemon)
	_config.add_source(&"party", _party)
	_config.add_source(&"summary", _summary)
	_config.add_source(&"look", _look)
	_config.add_source(&"quest_banner", _quest_banner)
	_config.add_source(&"pokedex", _pokedex)
	_config.add_source(&"trainer", _trainer_config)
	_config.add_source(&"audio", _audio)
	_config.add_source(&"berries", _berries)
	_config.add_source(&"daytime", _daytime)
	_config.add_source(
		&"battle", func() -> Dictionary: return _StudioBattleConfig.BATTLE.duplicate(true)
	)
	_config.add_source(
		&"nuzlocke", func() -> Dictionary: return _StudioBattleConfig.NUZLOCKE.duplicate(true)
	)
	_config.add_source(&"movement", func() -> Dictionary: return MOVEMENT.duplicate(true))
	_config.add_source(&"ride", func() -> Dictionary: return RIDE.duplicate(true))
	_config.add_source(&"particles", func() -> Dictionary: return PARTICLES.duplicate(true))
	_config.add_source(&"map", func() -> Dictionary: return MAP.duplicate(true))
	_keys_done = _StudioKeys.add_to_input_map()
	engine_texts.add_placeholder("text", texts.text_reference, texts.text_given)
	texts.language_of = engine_texts.reading_language
	_hooks.add(&"text_tokens", &"wildgrass_studio", texts.tokens)
	_hooks.add(&"path_cost", &"wildgrass_studio", path_cost)
	_battle_player = _StudioBattlePlayer.new(_paths, services.story)
	_hooks.add(&"battle_player_picture", &"wildgrass_studio", _battle_player.picture)
	_follower_talk = _StudioFollowerTalk.new(services.followers, services.events)
	_hooks.add(&"interact", &"wildgrass_studio", _follower_talk.on_interact)
	_clock = _StudioClock.new(
		services.daytime, services.story, services.maps, services.events, services.save
	)
	services.items.add_source(_items.read, _items.ids)
	services.quests.add_source(_quests.read_all)
	services.species.add_source(_species.read_species, _species.species_ids)
	services.types.add_source(_species.read_type, _species.type_ids)
	services.moves.add_source(_species.read_move, _species.move_ids)
	services.abilities.add_source(_species.read_ability, _species.ability_ids)
	services.natures.add_source(_species.read_nature, _species.nature_ids)
	services.pokedex.add_source(_species.read_dex, _species.dex_ids)
	services.encounters.add_source(_encounters.read, _encounters.ids)
	services.zones.add_source(_zones.read, _zones.ids)
	services.zones.add_world_map_source(_zones.read_world_map, _zones.world_map_ids)
	services.ribbons.add_source(_ribbons.read, _ribbons.ids)
	if services.battles != null:
		services.battles.trainers.add_source(_trainers.read_in_place, _trainers.ids)
	_hold_gender(services.story, services.trainer)
	_add_translations()


## Names Studio's words for events' scripts in the settings (feature 22),
## unless the game names its own. Done by `install()`.
func name_script_context() -> void:
	if str(ProjectSettings.get_setting(WgScriptContext.SETTING, "")).is_empty():
		ProjectSettings.set_setting(WgScriptContext.SETTING, SCRIPT_CONTEXT)
		_named_context = true


## Takes back the labels' translations, the script context it named and
## the keys it added: tests, a project switched.
func uninstall() -> void:
	if _named_context:
		ProjectSettings.set_setting(WgScriptContext.SETTING, "")
		_named_context = false
	for translation in _translations:
		TranslationServer.remove_translation(translation)
	_translations.clear()
	_StudioKeys.remove(_keys_done)
	_keys_done = {}
	var story: WgStoryService = _gender_story.get_ref() if _gender_story != null else null
	if story != null:
		story.release_flag(_StudioTrainer.GENDER_SWITCH)
	_gender_story = null


## Studio's gender switch read from the trainer and written to it: one
## gender, whether a script sets the switch or the trainer's gender.
func _hold_gender(story: WgStoryService, trainer: WgTrainerService) -> void:
	if story == null or trainer == null:
		return
	var read := func() -> bool: return trainer.girl
	var write := func(on: bool) -> void: trainer.girl = on
	story.hold_flag(_StudioTrainer.GENDER_SWITCH, read, write)
	_gender_story = weakref(story)


## A Studio config file, `Data/configs/<name>.json`; {} if missing.
func config_file(file_name: String) -> Dictionary:
	if not _files.has(file_name):
		var path := _paths.resolve(&"data", "configs/%s.json" % file_name)
		var data: Variant = (
			JSON.parse_string(FileAccess.get_file_as_string(path))
			if FileAccess.file_exists(path)
			else null
		)
		if FileAccess.file_exists(path) and not data is Dictionary:
			log.error(&"studio", "%s: not a JSON object" % path.get_file())
		_files[file_name] = data if data is Dictionary else {}
	return _files[file_name]


## The fields of `file` the engine has a use for, renamed.
func _fields(file_name: String, names: Dictionary) -> Dictionary:
	var data := config_file(file_name)
	var given := {}
	for key: String in names:
		if data.has(key):
			given[names[key]] = data[key]
	return given


func _display() -> Dictionary:
	return _fields(
		"display_config",
		{
			"gameResolution": "resolution",
			"windowScale": "window_scale",
			"isFullscreen": "fullscreen"
		}
	)


func _language() -> Dictionary:
	return _fields(
		"language_config",
		{
			"defaultLanguage": "default",
			"choosableLanguageCode": "choosable",
			"choosableLanguageTexts": "names"
		}
	)


func _save() -> Dictionary:
	if int(config_file("save_config").get("saveKey", 0)) != 0:
		log.warn(
			&"studio",
			(
				"save_config.json: saveKey is for Studio's binary saves; "
				+ "games are written as JSON, not encrypted"
			)
		)
	return _fields(
		"save_config",
		{"maximumSave": "slots", "baseFilename": "file", "isCanSaveOnAnySave": "save_anywhere"}
	)


func _options() -> Dictionary:
	return options_config(config_file("game_options_config"))


## The `options` config as Studio's options (its `game_options_config`):
## its order, each option as the engine shows it (`OPTIONS_SHOWN_AS`), the
## language last (Ludovic's choice: Studio has no such row; shown only when
## the game offers more than one), and its message speeds.
static func options_config(studio_options: Dictionary) -> Dictionary:
	var given := {"message_speeds": MESSAGE_SPEEDS.duplicate(), "message_speed": MESSAGE_SPEED}
	if studio_options.get("order") is Array:
		var order: Array[String] = []
		for id: Variant in studio_options["order"]:
			if OPTIONS_SHOWN_AS.has(str(id)):
				order.append_array(OPTIONS_SHOWN_AS[str(id)])
			else:
				order.append(str(id))
		if not order.has("language"):
			order.append("language")
		given["order"] = order
	return given


func _bag() -> Dictionary:
	var given := _fields("settings_config", {"maxBagItemCount": "max_count"})
	given["pockets"] = _StudioItems.pockets()
	# The reference's bag opens compact until its X turns it.
	given["info"] = "compact"
	given["battle_pockets"] = _StudioItems.BATTLE_POCKETS.duplicate()
	return given


## Studio's boxes (feature 33): its fifteen names, the current box's
## variable.
func _boxes() -> Dictionary:
	var given := _StudioData.BOXES_CONFIG.duplicate(true)
	var names := []
	for number in _StudioData.BOX_COUNT:
		names.append("{text:%d:%d}" % [_StudioData.BOX_NAMES, number])
	given["names"] = names
	return given


## Studio's splashes, its language at first launch, its controls' delay, its
## game's name, its title images when they exist; no prompt.
func _title() -> Dictionary:
	var given := _fields(
		"scene_title_config",
		{"isLanguageSelectionEnabled": "choose_language", "controlWaitTime": "controls_delay"}
	)
	var splashes: Variant = config_file("scene_title_config").get("additionalSplashes")
	if splashes is Array:
		given["splashes"] = (splashes as Array).map(
			func(splash: Variant) -> String:
				return _paths.resolve(&"graphics", TITLES + "%s.png" % splash)
		)
	given.merge(_fields("infos_config", {"gameTitle": "name"}))
	given["show_prompt"] = false
	var music := str(config_file("scene_title_config").get("bgmName", ""))
	if not music.is_empty():
		given["music"] = _paths.resolve(&"studio", music)
	for field: String in ["background", "logo"]:
		var path := _paths.resolve(
			&"graphics", TITLES + ("title" if field == "logo" else field) + ".png"
		)
		if _paths.exists(path):
			given[field] = path
	return given


## Studio's folders, and its sound design as named sounds
## (`_StudioSounds.named_sounds`), each played from the project's file by
## its name in the folder, found as Studio finds it (`Choose.wav` is
## `choose.wav`: a game exported tells case apart); one not found as named.
func _audio() -> Dictionary:
	var data := _paths.resolve(&"data", "")
	var sounds := _StudioSounds.named_sounds(
		config_file("sound_design_config"),
		func(_kind: String, design_name: String) -> String:
			var found := _StudioSounds.design_file(data, design_name)
			return found if not found.is_empty() else _paths.resolve(&"studio", design_name)
	)
	var given := {"folders": {"music": "bgm", "ambience": "bgs", "jingles": "me", "effects": "se"}}
	if not sounds.is_empty():
		given["sounds"] = sounds
	return given


## Studio's berry trees' sheets, where the project keeps its characters
## (feature 28).
func _berries() -> Dictionary:
	return {
		"planted_sheet": _paths.resolve(&"graphics", "characters/z_bp.png"),
		"sheets": _paths.resolve(&"graphics", "characters/z_b{number}.png")
	}


func _pokemon() -> Dictionary:
	var given := _fields("settings_config", {"pokemonMaxLevel": "max_level"})
	given.merge(_fields("stats", {"max_stat_ev": "max_ev", "max_total_ev": "max_ev_total"}))
	return given


## Studio's look (feature 27): its fonts, windowskins, interface pictures
## and frames where the project keeps them.
## The quests' banner as the reference draws it (feature 7).
func _quest_banner() -> Dictionary:
	return _StudioQuests.banner_config(_look())


func _look() -> Dictionary:
	return _StudioLookSource.read(
		_paths.resolve(&"data", ""),
		_paths.resolve(&"studio", "Fonts/"),
		_paths.resolve(&"graphics", "windowskins/"),
		_paths.resolve(&"graphics", "interface/")
	)


## The reference's day and night: its switches and variable of the moments,
## its hours and its sets of tones.
func _daytime() -> Dictionary:
	return _StudioDaytime.config()


## The party screen and evolutions as the reference's
## (`_StudioData.party_config()`).
func _party() -> Dictionary:
	return _StudioData.party_config(config_file("settings_config"))


## The summary's contest and ribbons pages and its conditions' limit, as
## the project's settings say (`_StudioData.summary_config()`).
func _summary() -> Dictionary:
	return _StudioData.summary_config(config_file("settings_config"), config_file("conditions"))


## The reference's Pokédex: the regional one if the project has it, and
## `POKEDEX`.
func _pokedex() -> Dictionary:
	var given := POKEDEX.duplicate()
	if _species.has_regional():
		given["dexes"] = ["regional"]
	return given


## The reference's badges: 6 regions of 8.
func _trainer_config() -> Dictionary:
	return {"badges": _StudioTrainer.badge_ids()}


## A translation per language of Studio's texts, saying the engine's labels
## with Studio's words.
func _add_translations() -> void:
	var by_column: Dictionary[String, Translation] = {}
	var columns := (_config.get_config(&"studio") as WgStudioConfig).columns
	var labels: Dictionary[String, String] = LABELS.merged(_StudioBattleTexts.labels())
	labels.merge(_StudioPcTexts.LABELS)
	labels.merge(_StudioWorldMapTexts.LABELS)
	for label: String in labels:
		var place := labels[label].split(":")
		var cells := texts.cells(int(place[0]), int(place[1]))
		for column: String in cells:
			if not by_column.has(column):
				var translation := Translation.new()
				translation.locale = _locale_of(column, columns)
				by_column[column] = translation
			# Studio's `%<name>s` is the engine's `{name}`, unless renamed.
			var line := _placeholders.sub(cells[column], "{$1}", true)
			var renamed: Dictionary = _StudioPcTexts.RENAMES.get(label, {})
			for studio_name: String in renamed:
				line = line.replace("{%s}" % studio_name, "{%s}" % renamed[studio_name])
			by_column[column].add_message(label, _label_codes(label, line))
	# Each language groups its money's digits as its code says.
	var money := texts.cells(int(MONEY_LINE.get_slice(":", 0)), int(MONEY_LINE.get_slice(":", 1)))
	for column: String in money:
		var found := _group.search(money[column])
		# Code 0000 (Korean, Japanese): the fallback language's group.
		if found != null and by_column.has(column) and found.get_string(1).hex_to_int() != 0:
			var code := found.get_string(1).to_upper()
			by_column[column].add_message(
				_Texts.GROUP_KEY, GROUPS.get(code, char(code.hex_to_int()))
			)
	for column: String in by_column:
		TranslationServer.add_translation(by_column[column])
		_translations.append(by_column[column])


## `line` with its `[VAR …]` codes as the engine's placeholders of
## `LABEL_VALUES` (a value naming several, each one's), the others left
## out. Its pauses (`[WAIT n]`) are the
## game's texts' (`text_tokens`), as any Studio text's.
func _label_codes(label: String, line: String) -> String:
	var named: Dictionary = LABEL_VALUES.get(
		label, _battle_values.get(label, _StudioPcTexts.VALUES.get(label, {}))
	)
	var said := _StudioCodes.genders(line)
	# A plural branch on a value the label names: that value's choice.
	said = _StudioCodes.plurals(
		said,
		func(value: String, lengths: int, after: String) -> Variant:
			if label.trim_suffix(".wild").trim_suffix(".foe") in LABEL_SINGULAR:
				return _StudioCodes.for_one(_named(named, "ITEM2(%s)" % value), lengths, after)
			var plural: Variant = _named(named, "NUMBRNCH(%s)" % value)
			return _StudioCodes.plural(str(plural), lengths, after) if plural != null else null
	)
	if LABEL_WORDS.has(label):
		said = _colored.sub(said, "{%s}" % LABEL_WORDS[label])
	if LABEL_NUMBERS.has(label):
		said = _last_number.sub(said, "{%s}" % LABEL_NUMBERS[label])
	if LABEL_FORMATS.has(label):
		var formats: Array = LABEL_FORMATS[label]
		var unit: String = formats[0]
		var metric := line.to_lower().ends_with(unit)
		for slot: String in [formats[1]] if metric else formats.slice(2):
			said = _printf.sub(said, "{%s}" % slot)
	if LABEL_COUNTS.has(label):
		said = "%s {%s}" % [said.rstrip(" "), LABEL_COUNTS[label]]
	if label in LABEL_ARTICLES:
		said = _article.sub(said, ARTICLE, true)
	said = _StudioCodes.articles(said, func(code: String) -> Variant: return _named(named, code))
	for found: RegExMatch in _codes.search_all(line):
		var value: Variant = _named(named, found.get_string(1))
		# Several names: each one's placeholder, spaced (a trainer's class and
		# name, one code in French).
		said = said.replace(
			found.get_string(), "{%s}" % str(value).replace(" ", "} {") if value != null else ""
		)
	if label in LABEL_BREAKS:
		said = _breaks.sub(said, "$1\n", true)
	return said


## The value `named` gives `code`: by the whole code, else by its name and
## first value (a number's second differs by language: `NUM7(0001,002C)`
## in English, `NUM7(0001,E07F)` in French); null if none.
func _named(named: Dictionary, code: String) -> Variant:
	if named.has(code):
		return named[code]
	var short := _short_code.search(code)
	return named.get(short.get_string(1) + ")") if short != null else null


## The Godot locale of a column: the one the config maps to it, else its code.
static func _locale_of(column: String, columns: Dictionary[String, String]) -> String:
	for locale: String in columns:
		if columns[locale].to_lower() == column:
			return locale
	return column
