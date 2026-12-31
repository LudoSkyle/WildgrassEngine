## Studio's lines saying the engine's labels (`wg.…`): the line of each,
## the placeholders its codes say, and the translations built from them.
extends RefCounted

const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _DialogFiles := preload("res://addons/wildgrass/studio/studio_dialog_files.gd")
const _StudioTexts := preload("res://addons/wildgrass/studio/studio_texts.gd")
const _StudioCodes := preload("res://addons/wildgrass/studio/studio_codes.gd")
const _StudioBattleTexts := preload("res://addons/wildgrass/studio/studio_battle_texts.gd")
const _StudioPcTexts := preload("res://addons/wildgrass/studio/studio_pc_texts.gd")
const _StudioWorldMapTexts := preload("res://addons/wildgrass/studio/studio_world_map_texts.gd")
const _StudioMiningTexts := preload("res://addons/wildgrass/studio/studio_mining_texts.gd")
const _StudioGiftTexts := preload("res://addons/wildgrass/studio/studio_mystery_gift_texts.gd")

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
	"wg.slot_machine.quit": "9000:115",
	"wg.voltorb.title": "9000:123",
	"wg.voltorb.welcome": "9000:124",
	"wg.voltorb.invite": "9000:125",
	"wg.voltorb.play": "9000:126",
	"wg.voltorb.info": "9000:127",
	"wg.voltorb.leave": "9000:128",
	"wg.voltorb.info_question": "9000:129",
	"wg.voltorb.rules": "9000:130",
	"wg.voltorb.clues": "9000:131",
	"wg.voltorb.memo": "9000:132",
	"wg.voltorb.back": "9000:133",
	"wg.voltorb.rules_said": "9000:134",
	"wg.voltorb.clues_said": "9000:135",
	"wg.voltorb.memo_said": "9000:136",
	"wg.voltorb.quit_question": "9000:137",
	"wg.voltorb.yes": "9000:95",
	"wg.voltorb.no": "9000:96",
	"wg.voltorb.pocketed": "9000:138",
	"wg.voltorb.level_down": "9000:139",
	"wg.voltorb.won": "9000:140",
	"wg.voltorb.all_found": "9000:141",
	"wg.voltorb.won_coins": "9000:142",
	"wg.voltorb.level_up": "9000:143",
	"wg.voltorb.lost": "9000:144",
	"wg.voltorb.level_label": "9000:145",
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
	"wg.controls.confirm": "8998:4",
	"wg.controls.confirm_help": "8998:13",
	"wg.controls.cancel": "8998:5",
	"wg.controls.cancel_help": "8998:14",
	"wg.controls.x": "8998:6",
	"wg.controls.x_help": "8998:15",
	"wg.controls.y": "8998:7",
	"wg.controls.y_help": "8998:16",
	"wg.controls.up": "8998:8",
	"wg.controls.up_help": "8998:17",
	"wg.controls.down": "8998:9",
	"wg.controls.down_help": "8998:18",
	"wg.controls.right": "8998:10",
	"wg.controls.right_help": "8998:19",
	"wg.controls.left": "8998:11",
	"wg.controls.left_help": "8998:20",
	"wg.controls.column_description": "8998:1",
	"wg.controls.column_binding": "8998:2",
	"wg.controls.key_select": "8998:22",
	"wg.controls.key_reset": "8998:24",
	"wg.controls.key_quit": "8998:25",
	"wg.controls.key_change": "8998:26",
	"wg.controls.key_cancel": "9000:13",
	"wg.controls.no_pad": "8998:28",
	"wg.controls.press": "8998:29",
	"wg.controls.invalid": "8998:30",
	"wg.controls.escape_ask": "8998:31",
	"wg.controls.escape_cancel": "8998:32",
	"wg.controls.escape_use": "8998:33",
	"wg.card.started_word": "100034:14",
	"wg.card.id_word": "100034:2",
	"wg.graveyard.memory": "9004:0",
	"wg.hall_of_fame.welcome": "100032:109",
	"wg.hall_of_fame.champion": "100032:111",
	"wg.hall_of_fame.champion_girl": "100032:112",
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
	"wg.party.trapped": "100020:36",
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
	"wg.summary.hatched_received": "100028:31",
	"wg.summary.hatched_found": "100028:29",
	"wg.summary.egg_received": "100028:79",
	"wg.summary.egg_found": "100028:80",
	"wg.summary.egg_received_long": "100028:81",
	"wg.summary.egg_found_long": "100028:82",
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
	"wg.field_moves.nothing_here": "100039:7",
	"wg.field_moves.scent_faded": "100039:8",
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
	"wg.use.ability": "100019:405",
	"wg.use.revived": "100022:115",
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
	"wg.party.no_effect": "100018:70",
	"wg.party.fuse_which": "100022:155",
	"wg.party.cannot_fuse": "100022:151",
	"wg.party.cannot_fuse_fainted": "100022:152",
	"wg.party.cannot_fuse_egg": "100022:153",
	"wg.party.no_room_to_separate": "100022:154",
	"wg.party.changed_form": "100022:157",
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
	"wg.radar.charging": "100039:6",
	"wg.radar.nothing": "100039:7",
	"wg.evolution.evolving": "100031:0",
	"wg.evolution.stopped": "100031:1",
	"wg.evolution.evolved": "100031:2",
	"wg.daycare.pokemon.male": "100036:34",
	"wg.daycare.pokemon.female": "100036:35",
	"wg.daycare.pokemon.none": "100036:36",
	"wg.hatching.oh": "100036:37",
	"wg.hatching.hatched": "100036:38",
	"wg.hatching.nickname": "100036:39",
	"wg.poison.cured": "100022:110",
	# The reference's own line, 22:185, is empty in Studio's texts.
	"wg.poison.fainted": "100019:0",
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
## The memo's placeholders in Studio's lines of an egg and of a Pokémon
## hatched from one: the day it was met or the egg got, the egg's day, the
## level, the zones.
const MEMO_VALUES: Dictionary[String, String] = {
	"NUM2(0000)": "year",
	"NUM2(0001)": "month",
	"NUM2(0002)": "day",
	"NUM3(0003)": "level",
	"0105(0004)": "zone",
	"NUM2(0005)": "egg_year",
	"NUM2(0006)": "egg_month",
	"NUM2(0007)": "egg_day",
	"0105(0008)": "egg_zone",
}
## The engine's placeholders that Studio's `[VAR …]` codes of a label's line
## say; every other code of the line says nothing, as Studio's text parser
## leaves it out.
const LABEL_VALUES: Dictionary[String, Dictionary] = {
	"wg.pokedex.number": {"NUM3(0000)": "number"},
	"wg.money.amount": {"NUM7(0000)": "money"},
	"wg.party.selected": {"PKNICK(0000)": "pokemon"},
	"wg.party.changed_form": {"PKNAME(0000)": "pokemon"},
	"wg.party.in_battle": {"PKNICK(0001)": "pokemon"},
	"wg.party.no_energy": {"PKNICK(0001)": "pokemon"},
	"wg.party.trapped": {"PKNICK(0001)": "pokemon"},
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
	"wg.use.ability": {"PKNICK(0000)": "pokemon", "ABILITY(0001)": "ability"},
	"wg.use.revived": {"PKNICK(0000)": "pokemon"},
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
	"wg.radar.charging": {"NUM2(0000)": "steps"},
	"wg.evolution.evolving": {"PKNICK(0000)": "pokemon"},
	"wg.evolution.stopped": {"PKNICK(0000)": "pokemon"},
	"wg.evolution.evolved": {"PKNICK(0000)": "pokemon", "PKNAME(0001)": "species"},
	"wg.daycare.pokemon.male": {"PKNAME(0000)": "pokemon", "NUM3(0001)": "level"},
	"wg.daycare.pokemon.female": {"PKNAME(0000)": "pokemon", "NUM3(0001)": "level"},
	"wg.daycare.pokemon.none": {"PKNAME(0000)": "pokemon", "NUM3(0001)": "level"},
	"wg.hatching.hatched": {"PKNAME(0000)": "pokemon"},
	"wg.hatching.nickname": {"PKNAME(0000)": "pokemon"},
	"wg.poison.cured": {"PKNICK(0000)": "pokemon"},
	"wg.poison.fainted": {"PKNICK(0000)": "pokemon"},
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
	"wg.summary.hatched_received": MEMO_VALUES,
	"wg.summary.hatched_found": MEMO_VALUES,
	"wg.summary.egg_received": MEMO_VALUES,
	"wg.summary.egg_found": MEMO_VALUES,
	"wg.summary.egg_received_long": MEMO_VALUES,
	"wg.summary.egg_found_long": MEMO_VALUES,
}
## The labels whose line names a word between two color codes: that word
## is the placeholder given (the nature sentence's nature's name).
const LABEL_WORDS: Dictionary[String, String] = {"wg.summary.nature": "nature"}
## The labels shown as Studio breaks them: a line break before a word and
## its colon that follow a number or a full stop (the memo's `Provenance :`).
const LABEL_BREAKS: Array[String] = [
	"wg.summary.met",
	"wg.summary.hatched_received",
	"wg.summary.hatched_found",
	"wg.summary.egg_received",
	"wg.summary.egg_found",
	"wg.summary.egg_received_long",
	"wg.summary.egg_found_long",
]
## The labels whose plural branches say their singular, their `.wild` and
## `.foe` lines too: the player is one (feature 33's "{player} used
## {item}.", a plural in French); a held item is one (Quick Claw's and
## White Herb's words, step 6fc; Leppa Berry's, design 39); the trainer
## is one (step 7; two at step 8); one item bought at a time, one refused
## (feature 34).
const LABEL_SINGULAR: Array[String] = [
	"wg.shop.one",
	"wg.shop.cannot_sell",
	"wg.battle.item.used",
	"wg.battle.quick_claw",
	"wg.battle.white_herb",
	"wg.battle.throat_spray",
	"wg.battle.restored_with_item",
	"wg.battle.berry_pp",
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
## imperial ones in order, as the reference tells them; the engine writes them.
const LABEL_FORMATS: Dictionary[String, Array] = {
	"wg.pokedex.weight": ["kg", "weight", "pounds"],
	"wg.pokedex.height": ["m", "height", "feet", "inches"]
}
## The labels whose line writes its number as `printf` does (`%d`): the
## value named, as Voltorb Flip's.
const LABEL_PRINTF: Dictionary[String, String] = {
	"wg.voltorb.invite": "level",
	"wg.voltorb.quit_question": "coins",
	"wg.voltorb.pocketed": "coins",
	"wg.voltorb.level_down": "level",
	"wg.voltorb.won_coins": "coins",
	"wg.voltorb.level_up": "level",
	"wg.voltorb.level_label": "level",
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


## A translation per language of Studio's `texts`, saying the engine's
## labels with Studio's words; `columns` the config's languages.
func translations(texts: _StudioTexts, columns: Dictionary[String, String]) -> Array[Translation]:
	var by_column: Dictionary[String, Translation] = {}
	var labels: Dictionary[String, String] = LABELS.merged(_StudioBattleTexts.labels())
	labels.merge(_StudioPcTexts.LABELS)
	labels.merge(_StudioWorldMapTexts.LABELS)
	labels.merge(_StudioMiningTexts.LABELS)
	labels.merge(_StudioGiftTexts.LABELS)
	for label: String in labels:
		var place := labels[label].split(":")
		var cells := texts.cells(int(place[0]), int(place[1]))
		for column: String in cells:
			if not by_column.has(column):
				var translation := Translation.new()
				translation.locale = _DialogFiles.locale_of(column, columns)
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
	var made: Array[Translation] = []
	made.assign(by_column.values())
	return made


## `line` with its `[VAR …]` codes as the engine's placeholders of
## `LABEL_VALUES` (a value naming several, each one's), the others left
## out. Its pauses (`[WAIT n]`) are the
## game's texts' (`text_tokens`), as any Studio text's.
func _label_codes(label: String, line: String) -> String:
	var named: Dictionary = LABEL_VALUES.get(
		label, _battle_values.get(label, _StudioPcTexts.VALUES.get(label, {}))
	)
	var said := _StudioCodes.genders(
		_StudioGiftTexts.said(label, _StudioMiningTexts.said(label, line))
	)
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
	if LABEL_PRINTF.has(label):
		said = _printf.sub(said, "{%s}" % LABEL_PRINTF[label], true)
	if LABEL_COUNTS.has(label):
		said = "%s {%s}" % [said.rstrip(" "), LABEL_COUNTS[label]]
	if label in LABEL_ARTICLES:
		said = _article.sub(said, ARTICLE, true)
	said = _StudioCodes.articles(said, func(code: String) -> Variant: return _named(named, code))
	said = _StudioCodes.say(
		_codes,
		said,
		func(found: RegExMatch) -> String:
			var value: Variant = _named(named, found.get_string(1))
			# Several names: each one's placeholder, spaced (a trainer's class
			# and name, one code in French).
			return "{%s}" % str(value).replace(" ", "} {") if value != null else ""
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
