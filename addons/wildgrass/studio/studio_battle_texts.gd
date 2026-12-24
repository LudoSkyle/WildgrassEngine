## The battles' words in Studio's lines (feature 33): each key of the
## engine's battle messages, and its placeholders. A message about a
## Pokémon has three lines in a row, as the reference reads them: the
## player's, a wild one's (`.wild`), a trainer's (`.foe`).
extends RefCounted

## The keys about a Pokémon: their first line, Studio's file 19 unless said.
const ABOUT_POKEMON: Dictionary[String, String] = {
	"wg.battle.used": "8999:12",
	"wg.battle.fainted": "100019:0",
	"wg.battle.mega.reacting": "100019:1165",
	"wg.battle.mega.evolved": "100019:1168",
	"wg.battle.mega.wish": "100019:1247",
	"wg.battle.super_effective": "100019:6",
	"wg.battle.not_very_effective": "100019:15",
	"wg.battle.no_effect": "100019:210",
	"wg.battle.avoided": "100019:213",
	"wg.battle.failed_to_affect": "100019:24",
	"wg.battle.unaffected": "100019:216",
	"wg.battle.status.poison": "100019:234",
	"wg.battle.status.toxic": "100019:237",
	"wg.battle.hurt_by_poison": "100019:243",
	"wg.battle.already.poison": "100019:249",
	"wg.battle.cannot.poison": "100019:252",
	"wg.battle.status.burn": "100019:255",
	"wg.battle.hurt_by_burn": "100019:261",
	"wg.battle.already.burn": "100019:267",
	"wg.battle.cannot.burn": "100019:270",
	"wg.battle.status.paralysis": "100019:273",
	"wg.battle.fully_paralyzed": "100019:276",
	"wg.battle.already.paralysis": "100019:282",
	"wg.battle.cannot.paralysis": "100019:285",
	"wg.battle.status.freeze": "100019:288",
	"wg.battle.frozen": "100019:288",
	"wg.battle.thawed": "100019:294",
	"wg.battle.already.freeze": "100019:297",
	"wg.battle.cannot.freeze": "100019:300",
	"wg.battle.melted": "100019:303",
	"wg.battle.status.sleep": "100019:306",
	"wg.battle.fast_asleep": "100019:309",
	"wg.battle.woke_up": "100019:312",
	"wg.battle.already.sleep": "100019:315",
	"wg.battle.stays_awake": "100019:318",
	"wg.battle.confused": "100019:345",
	"wg.battle.is_confused": "100019:348",
	"wg.battle.snapped_out": "100019:351",
	"wg.battle.already.confusion": "100019:354",
	"wg.battle.flinched": "100019:363",
	"wg.battle.recoil": "100019:378",
	"wg.battle.hp_restored": "100019:387",
	"wg.battle.cured.poison": "100019:246",
	"wg.battle.cured.burn": "100019:264",
	"wg.battle.cured.paralysis": "100019:279",
	"wg.battle.pumped": "100019:1007",
	"wg.battle.mist.protected": "100019:845",
	"wg.battle.safeguard.protected": "100019:842",
	"wg.battle.aqua_ring": "100019:601",
	"wg.battle.aqua_ring.restored": "100019:604",
	"wg.battle.perish_song.count": "100019:863",
	"wg.battle.laser_focus": "100019:1047",
	"wg.battle.rage": "100019:532",
	"wg.battle.afflicted": "100019:1077",
	"wg.battle.magnet_rise": "100019:658",
	"wg.battle.magnet_rise.ended": "100019:661",
	"wg.battle.freed_from_sky_drop": "100019:1131",
	"wg.battle.drained": "100019:905",
	"wg.battle.liquid_ooze": "100019:457",
	"wg.battle.crashed": "100019:908",
	"wg.battle.charge.fly": "100019:529",
	"wg.battle.charge.bounce": "100019:544",
	"wg.battle.charge.dig": "100019:538",
	"wg.battle.charge.dive": "100019:535",
	"wg.battle.charge.phantom_force": "100019:541",
	"wg.battle.charge.shadow_force": "100019:541",
	"wg.battle.charge.razor_wind": "100019:547",
	"wg.battle.charge.sky_attack": "100019:550",
	"wg.battle.charge.skull_bash": "100019:556",
	"wg.battle.charge.solar_beam": "100019:553",
	"wg.battle.charge.solar_blade": "100019:553",
	"wg.battle.charge.geomancy": "100019:1213",
	"wg.battle.charge.ice_burn": "100019:869",
	"wg.battle.charge.freeze_shock": "100019:866",
	"wg.battle.must_recharge": "100019:851",
	"wg.battle.foresaw": "100019:1080",
	"wg.battle.took_attack": "100019:1086",
	"wg.battle.protect": "100019:517",
	"wg.battle.protected": "100019:523",
	"wg.battle.braced": "100019:511",
	"wg.battle.endured": "100019:514",
	"wg.battle.center_of_attention": "100019:670",
	"wg.battle.helping_hand": "100019:1050",
	"wg.battle.ally_switch": "100019:1143",
	"wg.battle.telepathy": "100019:469",
	"wg.battle.sea_of_fire.hurt": "100019:1162",
	"wg.battle.quick_guard": "100019:800",
	"wg.battle.wide_guard": "100019:797",
	"wg.battle.hurt_by": "100019:372",
	"wg.battle.freed": "100019:375",
	"wg.battle.cant_escape_now": "100019:875",
	"wg.battle.cant_escape": "100019:878",
	"wg.battle.octolock": "100059:1978",
	"wg.battle.salt_cure": "100066:1594",
	"wg.battle.syrup_bomb": "100066:1746",
	"wg.battle.revived": "100066:1590",
	"wg.battle.fell_down": "100019:1134",
	"wg.battle.identified": "100019:369",
	"wg.battle.hp_full": "100019:896",
	"wg.battle.stats_reset": "100019:195",
	"wg.battle.stages_swapped": "100019:673",
	"wg.battle.power_swapped": "100019:676",
	"wg.battle.guard_swapped": "100019:679",
	"wg.battle.power_tricked": "100019:773",
	"wg.battle.stages_copied": "100019:1053",
	"wg.battle.power_shared": "100019:1102",
	"wg.battle.guard_shared": "100019:1105",
	"wg.battle.stages_reversed": "100019:1177",
	"wg.battle.belly_drum": "100019:613",
	"wg.battle.charging": "100019:664",
	"wg.battle.focused": "100019:1047",
	"wg.battle.nimble": "100019:1108",
	"wg.battle.trick_room": "100019:860",
	"wg.battle.gravity.refused": "100019:1092",
	"wg.battle.grounded": "100019:1089",
	"wg.battle.crafty_shield.protected": "100019:803",
	"wg.battle.wish": "100019:700",
	"wg.battle.healing_wish": "100019:697",
	"wg.battle.lunar_dance": "100019:694",
	"wg.battle.stockpiled": "100019:721",
	"wg.battle.stockpile.ended": "100019:724",
	"wg.battle.ingrain": "100019:736",
	"wg.battle.ingrain.restored": "100019:739",
	"wg.battle.ingrain.anchored": "100019:742",
	"wg.battle.nightmare": "100019:321",
	"wg.battle.nightmare.locked": "100019:324",
	"wg.battle.telekinesis": "100019:1146",
	"wg.battle.telekinesis.ended": "100019:1149",
	"wg.battle.electrify": "100019:1195",
	"wg.battle.powder": "100019:1210",
	"wg.battle.type_added": "100019:902",
	"wg.battle.dragged_out": "100019:848",
	"wg.battle.switched_items": "100019:682",
	"wg.battle.obtained": "100019:685",
	"wg.battle.ate_berry": "100019:776",
	"wg.battle.restored_with_item": "100019:914",
	"wg.battle.berry_pp": "100019:917",
	"wg.battle.micle_berry": "100019:1034",
	"wg.battle.is_hurt": "100019:402",
	"wg.battle.berry_weakened": "100019:219",
	"wg.battle.air_balloon": "100019:408",
	"wg.battle.air_balloon_popped": "100019:411",
	"wg.battle.primal_reversion": "100019:1241",
	"wg.battle.flame_orb": "100019:258",
	"wg.battle.toxic_orb": "100019:240",
	"wg.battle.smoke_ball": "100019:1010",
	"wg.battle.power_herb": "100019:1028",
	"wg.battle.sandstorm.buffeted": "100019:396",
	"wg.battle.stats_not_lowered": "100019:198",
	"wg.battle.cannot_be_confused": "100019:357",
	"wg.battle.shuddered": "100019:436",
	"wg.battle.forewarn": "100019:433",
	"wg.battle.pressure": "100019:487",
	"wg.battle.frisked": "100019:439",
	"wg.battle.two_abilities": "100059:2062",
	"wg.battle.mold_breaker": "100019:442",
	"wg.battle.teravolt": "100019:502",
	"wg.battle.turboblaze": "100019:505",
	"wg.battle.critical_on": "100019:384",
	"wg.battle.sweet_veil": "100019:1186",
	"wg.battle.flower_veil": "100019:1180",
	"wg.battle.hail.buffeted": "100019:399",
	"wg.battle.electric_terrain.protected": "100019:1207",
	"wg.battle.psychic_terrain.protected": "100059:1872",
	"wg.battle.accuracy_not_lowered": "100019:207",
	"wg.battle.attack_not_lowered": "100019:201",
	"wg.battle.defense_not_lowered": "100019:204",
	"wg.battle.poison_touch": "100019:472",
	"wg.battle.synchronized": "100019:1159",
	"wg.battle.flash_fire": "100019:427",
	"wg.battle.pickpocketed": "100019:460",
	"wg.battle.traced": "100019:381",
	"wg.battle.shadow_tag": "100019:881",
	"wg.battle.illusion_off": "100019:478",
	"wg.battle.loafing": "100019:445",
	"wg.battle.acquired": "100019:405",
	"wg.battle.swapped_abilities": "100019:508",
	"wg.battle.mummy": "100019:463",
	"wg.battle.lingering_aroma": "100066:1610",
	"wg.battle.tablets_of_ruin": "100066:1658",
	"wg.battle.sword_of_ruin": "100066:1654",
	"wg.battle.vessel_of_ruin": "100066:1650",
	"wg.battle.beads_of_ruin": "100066:1662",
	"wg.battle.supersweet_syrup": "100066:1750",
	"wg.battle.supreme_overlord": "100066:1666",
	"wg.battle.orichalcum_pulse": "100066:1686",
	"wg.battle.orichalcum_pulse.already": "100066:1690",
	"wg.battle.hadron_engine": "100066:1694",
	"wg.battle.hadron_engine.already": "100066:1698",
	"wg.battle.charged_up": "100066:1614",
	"wg.battle.mimicry": "100059:1212",
	"wg.battle.mimicry.ended": "100059:2002",
	"wg.battle.zero_to_hero": "100066:1618",
	"wg.battle.protosynthesis": "100066:1630",
	"wg.battle.protosynthesis.booster": "100066:1626",
	"wg.battle.protosynthesis.ended": "100066:1634",
	"wg.battle.quark_drive": "100066:1642",
	"wg.battle.quark_drive.booster": "100066:1638",
	"wg.battle.quark_drive.ended": "100066:1646",
	"wg.battle.heightened.attack": "100066:1702",
	"wg.battle.heightened.defense": "100066:1706",
	"wg.battle.heightened.special_attack": "100066:1710",
	"wg.battle.heightened.special_defense": "100066:1714",
	"wg.battle.heightened.speed": "100066:1718",
	"wg.battle.commander": "100066:1622",
	"wg.battle.taken_over": "100059:1902",
	"wg.battle.protean": "100019:899",
	"wg.battle.type_changed": "100019:899",
	"wg.battle.burned_out": "100059:1856",
	"wg.battle.fell_for_feint": "100019:526",
	"wg.battle.throat_chop": "100059:1860",
	"wg.battle.stole_boosts": "100059:1934",
	"wg.battle.burned_up": "100019:1114",
	"wg.battle.hurt_by_item": "100019:1044",
	"wg.battle.rocky_helmet": "100019:424",
	"wg.battle.rough_skin": "100019:430",
	"wg.battle.spikes.hurt": "100019:854",
	"wg.battle.stealth_rock.hurt": "100019:857",
	"wg.battle.sticky_web.caught": "100019:1222",
	"wg.battle.court_change": "100059:1970",
	"wg.battle.ability_suppressed": "100019:565",
	"wg.battle.embargo": "100019:727",
	"wg.battle.embargo.ended": "100019:730",
	"wg.battle.cannot_use": "100019:911",
	"wg.battle.disabled": "100019:592",
	"wg.battle.is_disabled": "100019:595",
	"wg.battle.disable_ended": "100019:598",
	"wg.battle.heal_blocked": "100019:884",
	"wg.battle.aroma_veil.protected": "100019:1183",
	"wg.battle.heal_block_ended": "100019:887",
	"wg.battle.heal_prevented": "100019:890",
	"wg.battle.heal_move_blocked": "100019:893",
	"wg.battle.substitute.put_in": "100019:785",
	"wg.battle.substitute.already": "100019:788",
	"wg.battle.substitute.took": "100019:791",
	"wg.battle.substitute.faded": "100019:794",
	"wg.battle.leech_seed.seeded": "100019:607",
	"wg.battle.leech_seed.sapped": "100019:610",
	"wg.battle.attract.fell": "100019:327",
	"wg.battle.attract.in_love": "100019:333",
	"wg.battle.attract.immobilized": "100019:336",
	"wg.battle.attract.over": "100019:339",
	"wg.battle.taunt.fell": "100019:568",
	"wg.battle.taunt.refused": "100019:571",
	"wg.battle.taunt.ended": "100019:574",
	"wg.battle.rest.stays_awake": "100019:451",
	"wg.battle.rest.healthy": "100019:638",
	"wg.battle.yawn.drowsy": "100019:667",
	"wg.battle.yawn.failed_to_affect": "100059:2048",
	"wg.battle.quick_claw": "100019:1031",
	"wg.battle.white_herb": "100019:1016",
	"wg.battle.throat_spray": "100019:950",
	"wg.battle.mirror_herb": "100019:1253",
	"wg.battle.fled": "100019:767",
	"wg.battle.schooling": "100059:1864",
	"wg.battle.schooling.ended": "100059:1868",
	"wg.battle.power_construct": "100059:1922",
	"wg.battle.harvested": "100019:475",
	"wg.battle.poltergeist": "100066:1470",
	"wg.battle.symbiosis": "100019:1219",
	"wg.battle.disguise.busted": "100059:1910",
	"wg.battle.uproar.caused": "100019:703",
	"wg.battle.uproar.woke": "100019:706",
	"wg.battle.uproar.kept_awake": "100019:709",
	"wg.battle.uproar.making": "100019:715",
	"wg.battle.uproar.calmed": "100019:718",
	"wg.battle.bide.storing": "100019:745",
	"wg.battle.bide.unleashed": "100019:748",
	"wg.battle.after_you": "100019:1140",
	"wg.battle.quash": "100019:1137",
	"wg.battle.dark_aura": "100019:1201",
	"wg.battle.fairy_aura": "100019:1204",
	"wg.battle.aura_break": "100019:1231",
	"wg.battle.focus_punch.focusing": "100019:616",
	"wg.battle.beak_blast.heating": "100059:1880",
	"wg.battle.shell_trap.set": "100059:1884",
	"wg.battle.shell_trap.failed": "100059:1888",
	"wg.battle.destiny_bond": "100019:626",
	"wg.battle.destiny_bond.taken": "100019:629",
	"wg.battle.mimic": "100019:688",
	"wg.battle.sketch": "100019:691",
	"wg.battle.spite": "100019:641",
	"wg.battle.grudge": "100019:632",
	"wg.battle.grudge.taken": "100019:635",
	"wg.battle.encore": "100019:559",
	"wg.battle.encore.ended": "100019:562",
	"wg.battle.torment": "100019:577",
	"wg.battle.torment.refused": "100019:580",
	"wg.battle.imprison": "100019:586",
	"wg.battle.imprison.refused": "100019:589",
	"wg.battle.snatch": "100019:751",
	"wg.battle.magic_coat": "100019:761",
}
## Bind and its kind's words (`wg.battle.bind.<move>`): Studio's first line
## in file 19, and whether its lines name the two Pokémon. Those of one
## have three lines (the player's Pokémon, a wild one, a trainer's);
## those of two have seven, by the bound one's side and its binder's: the
## player's Pokémon bound by a wild one (`""`) or by a trainer's
## (`.by_foe`), a wild one (`.wild`) or a trainer's (`.foe`) by the
## player's.
const BIND_LINES: Dictionary[String, Array] = {
	"bind": [806, true],
	"wrap": [813, true],
	"clamp": [820, true],
	"infestation": [1234, true],
	"whirlpool": [827, false],
	"fire_spin": [830, false],
	"magma_storm": [833, false],
	"sand_tomb": [836, false],
}
## Thief's words, by the two Pokémon's sides: the player's Pokémon
## stealing from a wild one (`""`) or a trainer's (`.from_foe`), a wild
## one (`.wild`) or a trainer's (`.foe`) from the player's.
const STOLE_LINES: Dictionary[String, String] = {
	"wg.battle.stole": "100019:1064",
	"wg.battle.stole.from_foe": "100019:1065",
	"wg.battle.stole.wild": "100019:1066",
	"wg.battle.stole.foe": "100019:1068",
}
## Corrosive Gas's words, by the two Pokémon's sides as
## `TWO_SIDED_LINES`, its lines not in a row.
const CORRODED_LINES: Dictionary[String, String] = {
	"wg.battle.corroded": "100059:2022",
	"wg.battle.corroded.at_wild": "100059:2023",
	"wg.battle.corroded.at_foe": "100059:2024",
	"wg.battle.corroded.wild": "100059:2026",
	"wg.battle.corroded.at_wild.wild": "100059:2027",
	"wg.battle.corroded.foe": "100059:2028",
	"wg.battle.corroded.at_foe.foe": "100059:2029",
}
## Words of a Pokémon about another, by both Pokémon's sides, each the
## first of seven lines in a row: a target of the foe's side, wild
## (`.at_wild`) or a trainer's (`.at_foe`) (`at_target()` of
## `move_procedure.gd`), then the user's, the player's (`""`), a wild one
## (`.wild`) or a trainer's (`.foe`): Lock-On's, Curse's, Sky Drop's,
## Transform's, Knock Off's, Bestow's, Snatch's, Reflect Type's.
const TWO_SIDED_LINES: Dictionary[String, int] = {
	"wg.battle.lock_on": 651,
	"wg.battle.curse": 1070,
	"wg.battle.sky_drop": 1124,
	"wg.battle.transformed": 644,
	"wg.battle.knocked_off": 1056,
	"wg.battle.bestowed": 1117,
	"wg.battle.snatched": 754,
	"wg.battle.reflect_type": 1095,
}
const TWO_SIDED_VARIANTS: Array[String] = [
	"", ".at_wild", ".at_foe", ".wild", ".at_wild.wild", ".foe", ".at_foe.foe"
]
## The keys about no Pokémon or the player's only, Struggle's name, the
## screen's words, and those whose three lines are not in a row (a Pledge
## waiting: 1152, 1156, 1158).
const OTHERS: Dictionary[String, String] = {
	"wg.battle.pay_day.scattered": "100018:128",
	"wg.battle.pay_day.picked_up": "100018:61",
	"wg.battle.go": "100018:12",
	"wg.battle.go.in_charge": "100018:22",
	"wg.battle.go.for_it": "100018:23",
	"wg.battle.go.little_more": "100018:24",
	"wg.battle.go.weak": "100018:25",
	"wg.battle.go.two": "100018:13",
	"wg.battle.go.three": "100018:14",
	"wg.battle.shift": "100059:316",
	"wg.battle.shift.foe": "100059:318",
	# A rotation battle's (feature 46): the first of each pair, the second
	# the same words.
	"wg.battle.rotate.left": "100018:39",
	"wg.battle.rotate.right": "100018:41",
	# A Safari battle's (feature 53): a wild Pokémon's lines.
	"wg.battle.safari.bait": "100071:1",
	"wg.battle.safari.mud": "100071:4",
	"wg.battle.safari.eating": "100071:7",
	"wg.battle.safari.angry": "100071:10",
	"wg.battle.safari.flees": "100071:13",
	"wg.battle.safari.watches": "100071:16",
	"wg.battle.safari.no_balls": "100071:18",
	"wg.battle.safari.balls_left": "100071:19",
	"wg.battle.come_back.switch": "100018:26",
	"wg.battle.come_back": "100018:27",
	"wg.battle.come_back.enough": "100018:28",
	"wg.battle.come_back.ok": "100018:29",
	"wg.battle.come_back.good_job": "100018:30",
	"wg.battle.what_will": "100018:71",
	"wg.battle.zen_mode": "100018:191",
	"wg.battle.zen_mode.ended": "100018:192",
	"wg.battle.lost.no_more": "100018:56",
	"wg.battle.lost.blacked_out": "100018:59",
	"wg.battle.lost.dropped": "100018:57",
	"wg.battle.trainer.challenge": "100018:8",
	"wg.battle.trainer.challenge.two": "100018:10",
	"wg.battle.trainer.challenge.three": "100073:0",
	"wg.battle.trainer.sent_out": "100018:15",
	"wg.battle.trainer.sent_out.two": "100018:16",
	"wg.battle.trainer.sent_out.three": "100018:17",
	"wg.battle.player.sent_out": "100018:18",
	"wg.battle.trainer.withdrew": "100018:31",
	"wg.battle.trainer.switch_offer": "100018:21",
	"wg.battle.trainer.defeated": "100018:46",
	"wg.battle.trainer.defeated.two": "100018:47",
	"wg.battle.trainer.prize": "100018:60",
	"wg.battle.trainer.paid": "100018:58",
	"wg.battle.gained": "100018:43",
	"wg.battle.gained.boosted": "100018:44",
	"wg.battle.gained.shared": "100018:45",
	"wg.battle.menu.fight": "100032:0",
	"wg.battle.menu.bag": "100032:1",
	"wg.battle.menu.pokemon": "100032:2",
	"wg.battle.menu.run": "100032:3",
	"wg.battle.shift.button": "100032:4",
	"wg.battle.target.super_effective": "8999:23",
	"wg.battle.target.no_effect": "8999:24",
	"wg.battle.target.not_very_effective": "8999:25",
	"wg.battle.target.effective": "8999:22",
	"wg.bag.catch_locked": "8999:20",
	"wg.battle.failed": "100018:74",
	"wg.battle.substitute.weak": "100018:129",
	"wg.battle.got_away": "100018:75",
	"wg.battle.no_escape": "100018:76",
	"wg.battle.cannot_escape": "100018:77",
	"wg.battle.no_running": "100018:79",
	"wg.battle.hurt_itself": "100018:83",
	"wg.battle.critical": "100018:84",
	"wg.battle.no_pp": "100018:85",
	"wg.battle.nothing": "100018:106",
	"wg.battle.struggle": "100006:165",
	"wg.battle.item.used": "100018:34",
	"wg.battle.item.no_effect": "100018:70",
	"wg.battle.item.fled": "100053:110",
	"wg.battle.mist": "100018:142",
	"wg.battle.mist.foe": "100018:143",
	"wg.battle.mist.ended": "100018:144",
	"wg.battle.mist.ended.foe": "100018:145",
	"wg.battle.tailwind": "100018:146",
	"wg.battle.tailwind.foe": "100018:147",
	"wg.battle.tailwind.ended": "100018:148",
	"wg.battle.tailwind.ended.foe": "100018:149",
	"wg.battle.lucky_chant": "100018:150",
	"wg.battle.lucky_chant.foe": "100018:151",
	"wg.battle.lucky_chant.ended": "100018:152",
	"wg.battle.lucky_chant.ended.foe": "100018:153",
	"wg.battle.crafty_shield": "100018:211",
	"wg.battle.crafty_shield.foe": "100018:212",
	"wg.battle.safeguard": "100018:138",
	"wg.battle.safeguard.foe": "100018:139",
	"wg.battle.safeguard.ended": "100018:140",
	"wg.battle.safeguard.ended.foe": "100018:141",
	"wg.battle.spikes": "100018:154",
	"wg.battle.spikes.foe": "100018:155",
	"wg.battle.spikes.gone": "100018:156",
	"wg.battle.spikes.gone.foe": "100018:157",
	"wg.battle.toxic_spikes": "100018:158",
	"wg.battle.toxic_spikes.foe": "100018:159",
	"wg.battle.toxic_spikes.gone": "100018:160",
	"wg.battle.toxic_spikes.gone.foe": "100018:161",
	"wg.battle.stealth_rock": "100018:162",
	"wg.battle.stealth_rock.foe": "100018:163",
	"wg.battle.stealth_rock.gone": "100018:164",
	"wg.battle.stealth_rock.gone.foe": "100018:165",
	"wg.battle.sticky_web": "100018:214",
	"wg.battle.sticky_web.foe": "100018:215",
	"wg.battle.sticky_web.gone": "100018:216",
	"wg.battle.sticky_web.gone.foe": "100018:217",
	"wg.battle.ball.shake_0": "100018:63",
	"wg.battle.ball.shake_1": "100018:64",
	"wg.battle.ball.shake_2": "100018:65",
	"wg.battle.ball.shake_3": "100018:66",
	"wg.battle.caught": "100018:67",
	"wg.battle.dex_added": "100018:68",
	"wg.battle.experience_screen": "8999:21",
	"wg.battle.ball.blocked": "100018:69",
	"wg.battle.nickname": "100030:0",
	"wg.box.sent": "100030:1",
	"wg.battle.hit_times": "100018:33",
	"wg.battle.changed_form": "100022:157",
	"wg.battle.magnitude.4": "100018:108",
	"wg.battle.magnitude.5": "100018:109",
	"wg.battle.magnitude.6": "100018:110",
	"wg.battle.magnitude.7": "100018:111",
	"wg.battle.magnitude.8": "100018:112",
	"wg.battle.magnitude.9": "100018:113",
	"wg.battle.magnitude.10": "100018:114",
	"wg.battle.metronome": "100018:126",
	"wg.battle.nature_power": "100018:127",
	"wg.battle.one_hit_ko": "100018:100",
	"wg.battle.no_effect_at_all": "100018:70",
	"wg.battle.unnerve": "100018:183",
	"wg.battle.unnerve.foe": "100018:182",
	"wg.battle.reflect": "100018:130",
	"wg.battle.reflect.foe": "100018:131",
	"wg.battle.reflect.ended": "100018:132",
	"wg.battle.reflect.ended.foe": "100018:133",
	"wg.battle.rainbow": "100018:170",
	"wg.battle.rainbow.foe": "100018:171",
	"wg.battle.rainbow.ended": "100018:172",
	"wg.battle.rainbow.ended.foe": "100018:173",
	"wg.battle.sea_of_fire": "100018:174",
	"wg.battle.sea_of_fire.foe": "100018:175",
	"wg.battle.sea_of_fire.ended": "100018:176",
	"wg.battle.sea_of_fire.ended.foe": "100018:177",
	"wg.battle.swamp": "100018:178",
	"wg.battle.swamp.foe": "100018:179",
	"wg.battle.swamp.ended": "100018:180",
	"wg.battle.swamp.ended.foe": "100018:181",
	"wg.battle.fickle_beam": "100066:1758",
	"wg.battle.pledge.joined": "100018:193",
	"wg.battle.pledge.waiting": "100019:1152",
	"wg.battle.pledge.waiting.wild": "100019:1156",
	"wg.battle.pledge.waiting.foe": "100019:1158",
	"wg.battle.light_screen": "100018:134",
	"wg.battle.light_screen.foe": "100018:135",
	"wg.battle.light_screen.ended": "100018:136",
	"wg.battle.light_screen.ended.foe": "100018:137",
	"wg.battle.water_sport": "100018:118",
	"wg.battle.water_sport.ended": "100018:119",
	"wg.battle.mud_sport": "100018:120",
	"wg.battle.mud_sport.ended": "100018:121",
	"wg.battle.magic_room": "100018:186",
	"wg.battle.magic_room.ended": "100018:187",
	"wg.battle.trick_room.ended": "100018:122",
	"wg.battle.gravity": "100018:123",
	"wg.battle.gravity.ended": "100018:124",
	"wg.battle.powder.exploded": "100018:259",
	"wg.battle.pain_split": "100018:117",
	"wg.battle.wonder_room": "100018:184",
	"wg.battle.wonder_room.ended": "100018:185",
	"wg.battle.happy_hour": "100018:255",
	"wg.battle.ion_deluge": "100018:257",
	"wg.battle.fairy_lock": "100018:258",
	"wg.battle.celebrate": "100018:267",
	"wg.battle.rain": "100018:88",
	"wg.battle.rain.ended": "100018:93",
	"wg.battle.sunny": "100018:87",
	"wg.battle.sunny.ended": "100018:92",
	"wg.battle.sandstorm": "100018:89",
	"wg.battle.sandstorm.raging": "100018:98",
	"wg.battle.sandstorm.ended": "100018:94",
	"wg.battle.hail": "100018:90",
	"wg.battle.hail.raging": "100018:99",
	"wg.battle.hail.ended": "100018:95",
	"wg.battle.fog": "100018:91",
	"wg.battle.fog.ended": "100018:96",
	"wg.battle.hardsun": "100018:271",
	"wg.battle.hardsun.ended": "100018:272",
	"wg.battle.hardsun.refused": "100018:278",
	"wg.battle.hardsun.evaporated": "100018:276",
	"wg.battle.hardrain": "100018:269",
	"wg.battle.hardrain.ended": "100018:270",
	"wg.battle.hardrain.refused": "100018:277",
	"wg.battle.hardrain.fizzled": "100018:275",
	"wg.battle.strong_winds": "100018:273",
	"wg.battle.strong_winds.ended": "100018:274",
	"wg.battle.strong_winds.refused": "100018:280",
	"wg.battle.strong_winds.weakened": "100018:279",
	"wg.battle.perish_song": "100018:125",
	"wg.battle.weather_gone": "100018:97",
	"wg.battle.electric_terrain": "100060:226",
	"wg.battle.electric_terrain.ended": "100060:227",
	"wg.battle.neutralizing_gas": "100060:407",
	"wg.battle.neutralizing_gas.ended": "100060:408",
	"wg.battle.grassy_terrain": "100060:222",
	"wg.battle.grassy_terrain.ended": "100060:223",
	"wg.battle.misty_terrain": "100060:224",
	"wg.battle.misty_terrain.ended": "100060:225",
	"wg.battle.psychic_terrain": "100060:346",
	"wg.battle.psychic_terrain.ended": "100060:347",
	"wg.battle.disguise": "100060:364",
	"wg.battle.teatime": "100060:404",
	"wg.battle.cannot_use_it": "100060:508",
	"wg.battle.stance_change.blade": "100018:252",
	"wg.battle.stance_change.shield": "100018:253",
}
## A stat's lines: its change's first line, then 3 lines a stat in
## `WgBattle.STAT_ORDER`.
const STAT_LINES: Dictionary[String, int] = {
	"rose": 27,
	"rose_sharply": 48,
	"rose_drastically": 69,
	"fell": 90,
	"fell_harshly": 111,
	"fell_severely": 132,
	"max": 153,
	"min": 174,
}


## Every key and its line.
static func labels() -> Dictionary[String, String]:
	var all: Dictionary[String, String] = OTHERS.duplicate()
	var about := ABOUT_POKEMON.duplicate()
	for change: String in STAT_LINES:
		for index in WgBattle.STAT_ORDER.size():
			about["wg.battle.stat.%s.%s" % [WgBattle.STAT_ORDER[index], change]] = (
				"100019:%d" % (STAT_LINES[change] + 3 * index)
			)
	for key: String in about:
		var place := str(about[key]).split(":")
		for variant in 3:
			all[key + ["", ".wild", ".foe"][variant]] = (
				"%s:%d" % [place[0], int(place[1]) + variant]
			)
	all.merge(STOLE_LINES)
	all.merge(CORRODED_LINES)
	for key: String in TWO_SIDED_LINES:
		for index in TWO_SIDED_VARIANTS.size():
			all[key + TWO_SIDED_VARIANTS[index]] = "100019:%d" % (TWO_SIDED_LINES[key] + index)
	for move: String in BIND_LINES:
		var first: int = BIND_LINES[move][0]
		var offsets := [1, 2, 3, 5] if BIND_LINES[move][1] else [0, 0, 1, 2]
		var variants := ["", ".by_foe", ".wild", ".foe"]
		for index in variants.size():
			all["wg.battle.bind.%s%s" % [move, variants[index]]] = (
				"100019:%d" % (first + offsets[index])
			)
	return all


## Every key's placeholders: Studio's codes and the engine's names.
static func values() -> Dictionary[String, Dictionary]:
	var all: Dictionary[String, Dictionary] = {}
	for key: String in labels():
		if key.begins_with("wg.battle.used"):
			all[key] = {"PKNAME(0000)": "pokemon", "MOVE(0000)": "move"}
		elif key.begins_with("wg.battle.bind."):
			all[key] = {"PKNICK(0000)": "pokemon", "PKNICK(0001)": "user"}
		elif key.begins_with("wg.battle.attract.in_love"):
			all[key] = {"PKNICK(0000)": "pokemon", "PKNICK(0001)": "loved"}
		elif (
			key.begins_with("wg.battle.melted")
			or key.begins_with("wg.battle.took_attack")
			or key.begins_with("wg.battle.charged_up")
			or (
				key.trim_suffix(".wild").trim_suffix(".foe")
				in [
					"wg.battle.hurt_by",
					"wg.battle.freed",
					"wg.battle.cannot_use",
					"wg.battle.disabled",
					"wg.battle.is_disabled",
					"wg.battle.heal_move_blocked",
					"wg.battle.gravity.refused",
					"wg.battle.taunt.refused",
					"wg.battle.forewarn",
					"wg.battle.mimic",
					"wg.battle.sketch",
					"wg.battle.grudge.taken",
					"wg.battle.imprison.refused",
				]
			)
		):
			all[key] = {"PKNICK(0000)": "pokemon", "MOVE(0001)": "move"}
		elif key.begins_with("wg.battle.spite"):
			all[key] = {"PKNICK(0000)": "pokemon", "MOVE(0001)": "move", "NUM1(0002)": "count"}
		elif (
			key.begins_with("wg.battle.type_added")
			or key.begins_with("wg.battle.protean")
			or key.begins_with("wg.battle.type_changed")
		):
			all[key] = {"PKNICK(0000)": "pokemon", "TYPE(0001)": "type"}
		elif key.begins_with("wg.battle.mimicry") and not key.contains(".ended"):
			all[key] = {"PKNICK(0000)": "pokemon", "0103(0001)": "type"}
		elif (
			key.begins_with("wg.battle.traced")
			or key.begins_with("wg.battle.shadow_tag")
			or key.begins_with("wg.battle.acquired")
			or key.begins_with("wg.battle.taken_over")
		):
			all[key] = {"PKNICK(0000)": "pokemon", "ABILITY(0001)": "ability"}
		elif key == "wg.battle.what_will":
			all[key] = {"010C(0000)": "pokemon"}
		elif (
			key.begins_with("wg.battle.lost.")
			or key in ["wg.battle.trainer.paid", "wg.battle.pay_day.picked_up"]
		):
			all[key] = {"TRNAME(0000)": "player", "NUM5(0001)": "money"}
		elif key == "wg.battle.safari.balls_left":
			all[key] = {"BALLS": "count"}
		elif key.begins_with("wg.battle.rotate."):
			all[key] = {"TRNAME(0000)": "trainer"}
		elif key == "wg.battle.player.sent_out":
			all[key] = {"TRNAME(0000)": "player", "PKNICK(0001)": "pokemon"}
		elif key == "wg.battle.trainer.prize":
			all[key] = {"TRNAME(0000)": "player", "NUM6(0001)": "money"}
		elif key == "wg.battle.trainer.challenge.three":
			# Each trainer's class at its own index, as the reference fills them.
			all[key] = {
				"010E(0000)": "title",
				"TRNAME(0001)": "name",
				"019E(0000)": "title name",
				"010E(0001)": "other_title",
				"TRNAME(0002)": "other_name",
				"019E(0001)": "other_title other_name",
				"010E(0002)": "third_title",
				"TRNAME(0003)": "third_name",
				"019E(0002)": "third_title third_name"
			}
		elif key.begins_with("wg.battle.trainer."):
			# French says the class and the name in one code; two trainers
			# (step 8), the second's after; three Pokémon, a triple's.
			all[key] = {
				"010E(0000)": "title",
				"TRNAME(0001)": "name",
				"019E(0000)": "title name",
				"PKNICK(0002)": "pokemon",
				"PKNICK(0003)": "other",
				"PKNICK(0004)": "third",
				"010E(0002)": "other_title",
				"TRNAME(0003)": "other_name",
				"019E(0002)": "other_title other_name"
			}
		elif key.begins_with("wg.battle.gained"):
			all[key] = {"010C(0000)": "pokemon", "NUM7(0001)": "exp", "NUMBRNCH(0001)": "plural"}
		elif key.begins_with("wg.battle.berry_pp"):
			all[key] = {"PKNICK(0000)": "pokemon", "ITEM2(0001)": "item", "MOVE(0002)": "move"}
		elif (
			key.begins_with("wg.battle.lock_on")
			or key.begins_with("wg.battle.curse")
			or key.begins_with("wg.battle.sky_drop")
			or key.begins_with("wg.battle.transformed")
			or key.begins_with("wg.battle.snatched")
			or key.begins_with("wg.battle.reflect_type")
			or key.begins_with("wg.battle.stages_copied")
			or key.begins_with("wg.battle.commander")
		):
			all[key] = {"PKNICK(0000)": "pokemon", "PKNICK(0001)": "target"}
		elif (
			key.begins_with("wg.battle.stole.")
			or key == "wg.battle.stole"
			or key.begins_with("wg.battle.frisked")
			or key.begins_with("wg.battle.knocked_off")
			or key.begins_with("wg.battle.bestowed")
		):
			all[key] = {"PKNICK(0000)": "pokemon", "PKNICK(0001)": "target", "ITEM2(0002)": "item"}
		elif key.begins_with("wg.battle.corroded"):
			# English says the item in a code of its own.
			all[key] = {
				"PKNICK(0000)": "pokemon",
				"PKNICK(0001)": "target",
				"0109(0002)": "item",
				"ITEM2(0002)": "item"
			}
		elif (
			key.begins_with("wg.battle.pumped")
			or key.begins_with("wg.battle.obtained")
			or key.begins_with("wg.battle.ate_berry")
			or key.begins_with("wg.battle.restored_with_item")
			or key.begins_with("wg.battle.pickpocketed")
			or key.begins_with("wg.battle.hurt_by_item")
			or key.begins_with("wg.battle.quick_claw")
			or key.begins_with("wg.battle.micle_berry")
			or key.begins_with("wg.battle.berry_weakened")
			or key.begins_with("wg.battle.flame_orb")
			or key.begins_with("wg.battle.toxic_orb")
			or key.begins_with("wg.battle.smoke_ball")
			or key.begins_with("wg.battle.power_herb")
			or key.begins_with("wg.battle.white_herb")
			or key.begins_with("wg.battle.throat_spray")
			or key.begins_with("wg.battle.burned_up")
			or key.begins_with("wg.battle.harvested")
		):
			all[key] = {"PKNICK(0000)": "pokemon", "ITEM2(0001)": "item"}
		elif key.begins_with("wg.battle.poltergeist"):
			# English and German say the item in a code of its own.
			all[key] = {"PKNICK(0000)": "pokemon", "0109(0001)": "item", "ITEM2(0001)": "item"}
		elif key.begins_with("wg.battle.symbiosis"):
			all[key] = {"PKNICK(0000)": "pokemon", "ITEM2(0001)": "item", "PKNICK(0002)": "ally"}
		elif key.begins_with("wg.battle.mega.reacting"):
			# The wild line names the trainer's item in the stone's place.
			var tool := "ITEM2(0002)" if key.ends_with(".wild") else "ITEM2(0003)"
			all[key] = {"PKNICK(0000)": "pokemon", "TRNAME(0001)": "trainer", "ITEM2(0002)": "item"}
			all[key][tool] = "tool"
		elif key.begins_with("wg.battle.mega.wish"):
			all[key] = {"PKNICK(0000)": "pokemon", "TRNAME(0001)": "trainer"}
		elif key.begins_with("wg.battle.mega.evolved"):
			all[key] = {"PKNICK(0000)": "pokemon", "PKNAME(0001)": "species"}
		elif key == "wg.battle.celebrate":
			all[key] = {"TRNAME(0000)": "player"}
		elif key == "wg.battle.item.used":
			all[key] = {"TRNAME(0000)": "player", "ITEM2(0001)": "item"}
		elif key == "wg.battle.item.fled":
			# Korean and Japanese say who used it.
			all[key] = {
				"TRNAME(0000)": "player",
				"0109(0001)": "item",
				"0110(0001)": "item",
				"ITEM2(0001)": "item"
			}
		elif (
			key
			in [
				"wg.battle.caught",
				"wg.battle.dex_added",
				"wg.battle.nickname",
				"wg.battle.changed_form"
			]
		):
			all[key] = {"PKNAME(0000)": "pokemon"}
		elif (
			key == "wg.battle.go.two"
			or key.begins_with("wg.battle.helping_hand")
			or key.begins_with("wg.battle.ally_switch")
			or key.begins_with("wg.battle.pledge.waiting")
		):
			all[key] = {"PKNICK(0000)": "pokemon", "PKNICK(0001)": "other"}
		elif key == "wg.battle.go.three":
			all[key] = {"PKNICK(0000)": "pokemon", "PKNICK(0001)": "other", "PKNICK(0002)": "third"}
		elif (
			key.begins_with("wg.battle.perish_song.count")
			or key.begins_with("wg.battle.stockpiled")
		):
			all[key] = {"PKNICK(0000)": "pokemon", "NUM1(0001)": "count"}
		elif key == "wg.battle.hit_times":
			all[key] = {"NUM1(0000)": "count", "NUMBRNCH(0000)": "plural"}
		elif key in ["wg.battle.metronome", "wg.battle.nature_power", "wg.battle.powder.exploded"]:
			all[key] = {"MOVE(0000)": "move"}
		elif key == "wg.box.sent":
			all[key] = {"PKNICK(0000)": "pokemon", "BOX(0001)": "box"}
		else:
			all[key] = {"PKNICK(0000)": "pokemon"}
	return all
