## The `battle` config (feature 33): the numbers of the battles' formulas.
## The defaults are the reference's, but where the main games differ, at
## least two of Bulbapedia, Poképédia and the Pokémon fandom wiki saying so
## and none saying otherwise (critical hits, sleep, confusion, multi-hit
## blows, fangs); a game may take the other numbers (in brackets) or its own.
class_name WgBattleConfig
extends WgConfig

## The main games' blows of a `multi_hit` move, drawn one in twenty: 2
## and 3 seven times each, 4 and 5 three times.
const MAIN_GAMES_MULTI_HIT: Array[int] = [
	2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 5, 5, 5
]
const _SKY_REACHING: Array[String] = [
	"gust",
	"gravity",
	"whirlwind",
	"thunder",
	"sky_uppercut",
	"twister",
	"smack_down",
	"hurricane",
	"thousand_arrows",
]

@export_group("Damage")
## The random factor, in percent: drawn from `random_min` to `random_max`.
@export var random_min := 85
@export var random_max := 100
## Same type attack bonus.
@export var stab := 1.5
## A critical hit's chance by its stage, out of 100 000; past the last
## stage, the last (the main games' since Generation VII; the reference's:
## 6250, 12 500, 50 000, 100 000).
@export var critical_rates: Array[int] = [0, 4167, 12500, 50000, 100000]
@export var critical_factor := 1.5
## A move reaching more than one Pokémon in a double battle deals this
## much to each (step 8; the main games' 0.75).
@export var spread_factor := 0.75

@export_group("Statuses")
## A paralysed Pokémon's speed, times this (0.5).
@export var paralysis_speed := 0.25
## The percent chance a paralysed Pokémon cannot act.
@export var paralysis_chance := 25
## Poison and burn take max HP / this each turn (burn: 16).
@export var poison_fraction := 8
@export var burn_fraction := 8
## Toxic takes max HP × n / this, n growing each turn.
@export var toxic_fraction := 16
## A burnt Pokémon's physical damage, times this.
@export var burn_damage := 0.5
## Sleep's count drawn from `sleep_min` to `sleep_max`, one less each try to
## act: asleep `sleep_min - 1` to `sleep_max - 1` turns, 1 to 3 as the main
## games since Generation V (the reference's: 2 to 5, 1 to 4 turns).
@export var sleep_min := 2
@export var sleep_max := 4
## The percent chance a frozen Pokémon thaws at each try to act.
@export var thaw_chance := 20
## Confusion's turns, drawn from `confusion_min` to `confusion_max`.
@export var confusion_min := 2
@export var confusion_max := 5
## The percent chance a confused Pokémon hurts itself: 1 in 3, as the main
## games since Generation VII (the reference's: 50).
@export var confusion_chance := 33
## The power of the blow a confused Pokémon gives itself.
@export var confusion_power := 40

@export_group("Running away")
## `rand(256) < speed × flee_speed / (foe's speed / 4) + flee_try × tries`.
@export var flee_speed := 32
@export var flee_try := 30
## A story flag that keeps the player from running away, cleared once the
## battle ends (the reference's switch 41); empty: none.
@export var no_escape_flag := ""

@export_group("Results")
## A story flag for each result a battle ends with (`won`, `lost`, `fled`,
## `caught`, `blown_away`, `foe_fled`): once a battle is played, the flag of
## its result is on and the others listed are off. Two results may share a
## flag. Empty: none.
@export var result_flags: Dictionary[String, String] = {}

@export_group("An ally in the wild")
## A story value naming the trainer who fights beside the player in the
## wild (the reference's variable 36): its value `n` names the trainer
## `wild_ally_format % n`, 0 none. While it names one, a wild encounter
## brings two Pokémon, fought two at a time beside it. Empty: never. The
## second, a second trainer beside it (the reference's variable 38): while
## it names one, an encounter brings three, fought three at a time.
@export var wild_ally_variable := ""
@export var wild_second_ally_variable := ""
@export var wild_ally_format := "%d"

@export_group("Experience")
## Story flags, each set by the game: no experience at all (the reference's
## switch 42); the scaled formula, `((2Ne + 10) / (Ne + Nr + 10))^2.5`, its
## shares by 5 instead of 7 (switch 50); only those that met the foe or
## hold `exp_share_item` gain (switch 40). Empty: never.
@export var no_experience_flag := ""
@export var scaled_experience_flag := ""
@export var hard_experience_flag := ""
## The Exp. Share: in the bag, every able Pokémon gains its share; held,
## its holder gains a part even if it did not fight.
@export var exp_share_item := "exp_share"
## Held items that give 1.5 times the experience (the Lucky Egg).
@export var lucky_items: Array[String] = ["lucky_egg"]
## Friendship gained at a level: +5 under 100, +4 under 200, +3 above;
## times a held item's factor, rounded down; then, if any is gained, plus
## the bonus of the ball it was caught in (the Luxury Ball's 1).
@export var friendship_levels: Array[int] = [5, 4, 3]
@export var friendship_balls: Dictionary[String, int] = {"luxury_ball": 1}
@export var friendship_items: Dictionary[String, float] = {"soothe_bell": 1.5}
## Held items that double the EVs gained (the Macho Brace), and those that
## add `ev_item_bonus` to one stat (the Power items).
@export var ev_doubling_items: Array[String] = ["macho_brace"]
@export var ev_items: Dictionary[String, String] = {
	"power_weight": "hp",
	"power_bracer": "attack",
	"power_belt": "defense",
	"power_lens": "special_attack",
	"power_band": "special_defense",
	"power_anklet": "speed",
}
@export var ev_item_bonus := 4

@export_group("Losing")
## The money lost: `payout[badges] × the party's highest level`, its last
## one past the table (the reference's); the badges are the trainer's.
@export var payout: Array[int] = [8, 16, 24, 36, 48, 64, 80, 100, 120]
## Story values holding the return point: its map's number (the `map`
## config's `numbers`) and its cell. Empty, or map 0: the party is healed
## where the player stands.
@export var return_map_variable := ""
@export var return_x_variable := ""
@export var return_y_variable := ""
## The common event started once the player is back (it heals the party);
## 0: none.
@export var defeat_common_event := 0

@export_group("Trainers")
## Held items that double the money won from a trainer, held by one of the
## player's Pokémon that met a foe (the Amulet Coin, the Luck Incense).
@export var prize_items: Array[String] = ["amulet_coin", "luck_incense"]
## What each AI level sees and may do, 0 (the wild one) to 7, as the
## reference's: `power`, `effectiveness`, `kind` (the move's own
## weighing), `switch`, `items` (a boost), `mega` (Mega Evolve whenever it
## can, step 11), `target`
## (step 8), `heal` (an HP item, a cure), `read_moves` (the moves the
## player's Pokémon used, to switch). A trainer's `ai` is its level.
@export var ai_levels: Array[Array] = [
	[],
	["power"],
	["power", "effectiveness"],
	["power", "effectiveness", "kind"],
	["power", "effectiveness", "kind", "switch", "items", "mega"],
	["power", "effectiveness", "kind", "switch", "items", "mega", "target"],
	["power", "effectiveness", "kind", "switch", "items", "mega", "target", "heal"],
	["power", "effectiveness", "kind", "switch", "items", "mega", "target", "heal", "read_moves"],
]
## The species that Mega Evolve knowing a move, with no stone (step 11):
## species → `{move, form}`, as the reference's Rayquaza.
@export var mega_moves: Dictionary = {"rayquaza": {"move": "dragon_ascent", "form": 30}}
## The share of its HP at or under which the AI uses an HP item.
@export var ai_heal_threshold := 0.1
## The items the AI may use from its bag: the boosts; the HP items; the
## cures by status (`poison` for `toxic` too). The reference's.
@export var ai_boost_items: Array[String] = [
	"x_attack", "x_sp_atk", "x_speed", "x_defense", "x_sp_def", "dire_hit", "guard_spec"
]
@export var ai_heal_items: Array[String] = [
	"full_restore",
	"hyper_potion",
	"energy_root",
	"moomoo_milk",
	"lemonade",
	"super_potion",
	"energy_powder",
	"soda_pop",
	"fresh_water",
	"potion",
	"berry_juice",
	"sweet_heart",
	"sitrus_berry",
	"oran_berry",
]
@export var ai_cure_items: Dictionary[String, Array] = {
	"poison":
	[
		"antidote",
		"full_heal",
		"heal_powder",
		"lava_cookie",
		"old_gateau",
		"pecha_berry",
		"lum_berry",
		"casteliacone",
		"lumiose_galette",
		"shalour_sable",
	],
	"burn":
	[
		"burn_heal",
		"full_heal",
		"heal_powder",
		"lava_cookie",
		"old_gateau",
		"rawst_berry",
		"lum_berry",
		"casteliacone",
		"lumiose_galette",
		"shalour_sable",
	],
	"paralysis":
	[
		"paralyze_heal",
		"full_heal",
		"heal_powder",
		"lava_cookie",
		"old_gateau",
		"cheri_berry",
		"lum_berry",
		"casteliacone",
		"lumiose_galette",
		"shalour_sable",
	],
	"freeze":
	[
		"ice_heal",
		"full_heal",
		"heal_powder",
		"lava_cookie",
		"old_gateau",
		"aspear_berry",
		"lum_berry",
		"casteliacone",
		"lumiose_galette",
		"shalour_sable",
	],
	"sleep":
	[
		"awakening",
		"full_heal",
		"heal_powder",
		"lava_cookie",
		"old_gateau",
		"blue_flute",
		"chesto_berry",
		"lum_berry",
		"casteliacone",
		"lumiose_galette",
		"shalour_sable",
	],
}

@export_group("Catching")
## The catch rate's status factor, by status (the reference's).
@export var catch_status_rates: Dictionary[String, float] = {
	"sleep": 2.5,
	"freeze": 2.5,
	"poison": 1.5,
	"toxic": 1.5,
	"paralysis": 1.5,
	"burn": 1.5,
}
## Species caught by any ball but the Beast Ball at a tenth of their rate,
## by it at five times (the reference's Ultra Beasts).
@export var ultra_beasts: Array[String] = [
	"nihilego",
	"buzzwole",
	"pheromosa",
	"xurkitree",
	"celesteela",
	"kartana",
	"guzzlord",
	"poipole",
	"naganadel",
	"stakataka",
	"blacephalon",
]
## The critical capture: from each count of species caught, its factor
## (none under the first), as the reference's.
@export var critical_capture_counts: Array[int] = [31, 151, 301, 451, 601]
@export var critical_capture_factors: Array[float] = [0.5, 1.0, 1.5, 2.0, 2.5]
## A story flag that blocks every ball (the reference's switch 43); empty:
## none.
@export var no_catch_flag := ""
## A ball blocked (a trainer's Pokémon, the flag) is lost, as the main
## games; else it goes back to the bag, as the reference's.
@export var blocked_ball_lost := false
## Story conditions the balls' rules read (feature 32's): the player in a
## cave (the Dusk Ball), surfing (the Dive Ball), at night. Empty: never.
@export var cave_condition := ""
@export var surfing_condition := ""
@export var night_condition := "time:night"
## Asks whether to give a caught Pokémon a nickname.
@export var nickname_question := true

@export_group("Screen")
## The battle screen's key (an action of the input map) held to play it
## `fast_factor` times faster: the reference's HOME. Empty: none.
@export var fast_action := ""
@export var fast_factor := 4.0
## The key (an action of the input map) that, on the menu, hides the box
## to show the player's bars, and back (step 8): the reference's Y. Empty:
## none.
@export var bars_action := "ui_focus_prev"
## The key (an action of the input map) that, on the moves, asks the
## chosen Pokémon to Mega Evolve with its move, and back (step 11): the
## reference's Y. Empty: none.
@export var mega_action := "ui_focus_prev"
## The key (an action of the input map) that, on the moves, shows the
## chosen move's description, and back (step 9): the reference's X. Empty:
## none.
@export var description_action := "ui_focus_next"
## A message in the battle's box goes on by itself after these seconds
## (the reference's 120 frames).
@export var message_seconds := 2.0
## The story value holding the id of the transition into a battle (step 9),
## a wild one's or a trainer's. Empty: 0, the default.
@export var transition_variable := ""
## Where a trainer's picture comes back at the end of its battle, its feet's
## middle on the 320×240 screen (`[242, 108]`, over the foe's place); two or
## three stand side by side around it, as the first games'. (0, 0): where
## it stood for its challenge.
@export var trainer_return := Vector2.ZERO
## The story condition keeping the background an event chose
## (`WgBattlesService.background`) across a warp. Empty: a warp forgets it.
@export var background_kept_condition := ""
## A story flag sending a trainer's first Pokémon out without a ball, as a
## follower would come (the reference's switch 45): read and cleared as a
## trainer's battle starts. Empty: none.
@export var no_ball_flag := ""
## The player's picture from behind on the battle screen (step 9), its
## frames one under the other, each as wide as high: a texture's path, or
## a picture's file. The
## battle's own (`WgBattleSetup.player_picture`), then the
## `battle_player_picture` hook, come first. Empty: none.
@export var player_picture := ""
## A doll's pictures (Substitute) on the battle screen, from the front (a
## foe's) and from behind (the player's side's): a texture's path, or a
## picture's file. Empty, or none there: the Pokémon keeps its own, its
## words still said.
@export var substitute_front := ""
@export var substitute_back := ""

@export_group("Struggle")
## A Pokémon struggling loses max HP / this.
@export var struggle_recoil := 4

@export_group("Moves")
## A `multi_hit` move's blows: one of these, drawn: 2 and 3 35 % each, 4
## and 5 15 %, as the main games since Generation V (the reference's: 2,
## 2, 2, 3, 3, 5, 4, 3, 2 and 3 three times in eight, 4 and 5 once).
@export var multi_hit_counts: Array[int] = MAIN_GAMES_MULTI_HIT.duplicate()
## A `recoil` move's user loses the damage it dealt / its move's factor
## here, else / `recoil_factor` (the reference's).
@export var recoil_factors: Dictionary[String, float] = {
	"brave_bird": 3.0,
	"double_edge": 3.0,
	"chloroblast": 2.0,
	"flare_blitz": 3.0,
	"head_charge": 4.0,
	"head_smash": 2.0,
	"light_of_ruin": 2.0,
	"shadow_end": 2.0,
	"submission": 4.0,
	"take_down": 4.0,
	"volt_tackle": 3.0,
	"wave_crash": 3.0,
	"wild_charge": 4.0,
	"wood_hammer": 3.0,
}
@export var recoil_factor := 4.0
## An `absorb` move's user gets back the damage it dealt / its move's
## factor here, else / `drain_factor` (the reference's: half, three
## quarters).
@export var drain_factors: Dictionary[String, float] = {
	"draining_kiss": 4.0 / 3.0, "oblivion_wing": 4.0 / 3.0
}
@export var drain_factor := 2.0
## A `fixed_damage` move's damage, by move; 1 for one not here.
@export var fixed_damages: Dictionary[String, int] = {"sonic_boom": 20, "dragon_rage": 40}
## A one-hit KO move's chance: the user's level less the target's, plus
## this.
@export var ohko_chance := 30
## A fang move's status and flinch each drawn on its chance (the main
## games'); else the chance drawn once, then one of the two (the
## reference's).
@export var fang_apart := true
## A two-turn move's stages on its first turn (Skull Bash's Defense).
@export var charge_stages: Dictionary[String, Dictionary] = {"skull_bash": {"defense": 1}}
## The two-turn moves that put their user out of reach on their first
## turn, each with the moves that still reach it.
@export var out_of_reach_moves: Dictionary[String, Array] = {
	"dig": ["earthquake", "fissure", "magnitude"],
	"fly": _SKY_REACHING,
	"bounce": _SKY_REACHING,
	"sky_drop": _SKY_REACHING,
	"dive": ["surf", "whirlpool"],
	"phantom_force": [],
	"shadow_force": [],
}
## The moves only a species may use, else "But it failed!", as the main
## games: a move's id -> its species' id, `/` and a form to ask for one
## (Dark Void, Darkrai's; Hyperspace Fury, Hoopa Unbound's; Techno Blast,
## Genesect's; Aura Wheel, Morpeko's, as the reference's).
@export var one_species_moves: Dictionary[String, String] = {
	"dark_void": "darkrai",
	"hyperspace_fury": "hoopa/1",
	"techno_blast": "genesect",
	"aura_wheel": "morpeko"
}
## What a move becomes from a species' form, as the reference's: a move's id
## -> `species/form` (or the species alone, any other form) -> `power` and
## `blows` (Water Shuriken, always three of 20 from Ash-Greninja), `type`
## (Raging Bull from Paldean Tauros, Aura Wheel from a hungry Morpeko).
@export var form_moves: Dictionary[String, Dictionary] = {
	"water_shuriken": {"greninja/1": {"power": 20, "blows": 3}},
	"raging_bull":
	{
		"tauros/1": {"type": "fighting"},
		"tauros/2": {"type": "fire"},
		"tauros/3": {"type": "water"},
	},
	"aura_wheel": {"morpeko/1": {"type": "dark"}},
}
## The status an item thrown by Fling gives its target, as the
## reference's, given with all its tests: an item's id -> its status.
@export var fling_statuses: Dictionary[String, String] = {
	"flame_orb": "burn",
	"toxic_orb": "toxic",
	"poison_barb": "poison",
	"light_ball": "paralysis",
	"king_s_rock": "flinch",
	"razor_fang": "flinch",
}
## Secret Power's effect by the battle's place (`current_place()` of
## `WgBattle`), as the reference's: a status (`status`) or a stage
## (`stat`, `stages`); a place not here keeps the move off.
@export var secret_power_effects: Dictionary[String, Dictionary] = {
	"regular_ground": {"status": "paralysis"},
	"building": {"status": "paralysis"},
	"grass": {"status": "sleep"},
	"desert": {"stat": "accuracy", "stages": -1},
	"cave": {"status": "flinch"},
	"water": {"stat": "attack", "stages": -1},
	"shallow_water": {"stat": "speed", "stages": -1},
	"snow": {"status": "freeze"},
	"icy_cave": {"status": "freeze"},
	"volcanic": {"status": "burn"},
	"burial": {"status": "flinch"},
	"soaring": {"stat": "speed", "stages": -1},
	"misty_terrain": {"stat": "special_attack", "stages": -1},
	"grassy_terrain": {"status": "sleep"},
	"electric_terrain": {"status": "paralysis"},
	"psychic_terrain": {"stat": "speed", "stages": -1},
}
## Pickup's finds by place (`grass`, `cave`, `water`, `common`), each
## eleven rows of ten items, as `pickup_items.gd`'s; empty: those.
@export var pickup_items: Dictionary[String, Array] = {}
## Camouflage's type by the battle's place (`current_place()` of
## `WgBattle`), as the reference's; a place not here keeps the move off.
@export var camouflage_types: Dictionary[String, String] = {
	"regular_ground": "normal",
	"building": "normal",
	"grass": "grass",
	"desert": "ground",
	"cave": "rock",
	"water": "water",
	"shallow_water": "ground",
	"snow": "ice",
	"icy_cave": "ice",
	"volcanic": "fire",
	"burial": "ghost",
	"soaring": "flying",
	"misty_terrain": "fairy",
	"grassy_terrain": "grass",
	"electric_terrain": "electric",
	"psychic_terrain": "psychic",
	"space": "dragon",
	"ultra_space": "dragon",
}
## The moves that deal twice their damage to a Pokémon out of reach by
## one of these, as the main games: Earthquake and Magnitude
## underground, Gust and Twister in the air, Surf and Whirlpool underwater.
@export var out_of_reach_doubled: Dictionary[String, Array] = {
	"dig": ["earthquake", "magnitude"],
	"fly": ["gust", "twister"],
	"bounce": ["gust", "twister"],
	"dive": ["surf", "whirlpool"],
}
## The procedures of the moves that reach a Pokémon out of reach.
@export var reaching_procedures: Array[String] = [
	"weather", "terrain", "spike", "toxic_spike", "stealth_rock", "fairy_lock", "sky_drop"
]
## Outrage's turns in all: one of these, drawn.
@export var rampage_turns: Array[int] = [2, 3]
## Future Sight hits at the end of the turn this many turns on, counting
## the turn it is used (3: the turn after next).
@export var future_turns := 3
## Protect and its kind after a row of successes: a chance of 1 in this
## to the row's power (1/3, 1/9…), the row counted up to `protect_row_most`.
@export var protect_divisor := 3.0
@export var protect_row_most := 6
## Spiky Shield: a user with contact loses its max HP / this (the
## reference: its HP left / this).
@export var spiky_shield_part := 8
## King's Shield: a user with contact gets these Attack stages.
@export var kings_shield_attack := -1
## Spite: the PP it cuts from its target's last move, at most those left.
@export var spite_pp := 4
## Encore: the turns it lasts, the one it is used on counted, as the
## reference's.
@export var encore_turns := 3
## The moves Encore never makes its target use again, as the reference's.
@export var encore_excluded: Array[String] = [
	"encore", "mimic", "mirror_move", "sketch", "struggle", "transform"
]
## Bind and its kind: the turns a Pokémon is bound, one of these drawn.
@export var bind_turns: Array[int] = [4, 5]
## A Pokémon bound loses its max HP / this at each end of turn.
@export var bind_part := 8
## Its user holding a Binding Band: its max HP / this instead (the main
## games'; the reference: `bind_part`).
@export var binding_band_part := 6
## Its user holding a Grip Claw: bound this many turns (the main games';
## the reference: `bind_turns`).
@export var grip_claw_turns := 7
## The held items that let their holder switch out whatever holds it in
## (Wrap, Mean Look, Arena Trap), not run away: Shed Shell, as the main
## games (the reference: none).
@export var free_switch_items: Array[String] = ["shed_shell"]
## The moves that, once they hit, lift their target's protection (Protect,
## Detect…) for the rest of the turn, as the main games (the reference:
## none).
@export var protect_lifting: Array[String] = ["phantom_force", "shadow_force", "hyperspace_fury"]
## The moves that fail with no ally next to their user, as the main games
## (the reference: in a single battle, they aim at the foe).
@export var ally_only_moves: Array[String] = ["aromatic_mist", "hold_hands"]
## Reflect and Light Screen: their turns on a side, counting the turn they
## are raised; with a Light Clay held, `light_clay_turns`.
@export var wall_turns := 5
@export var light_clay_turns := 8
## The damage on a side behind a wall, times this (0.5) in a single
## battle; in a double battle, and behind Reflect or Light Screen in a
## triple as the main games, times `double_wall_factor` (2/3).
@export var wall_factor := 0.5
@export var double_wall_factor := 2.0 / 3.0
## Mud Sport and Water Sport: their turns, counting the turn they are
## used, and the power of the moves they weaken, times this (the main
## games: 1/3; the reference: 0.5).
@export var sport_turns := 5
@export var sport_factor := 1.0 / 3.0
## The weather's turns, counting the turn it starts; with its rock held
## (Damp Rock…), `weather_rock_turns`.
@export var weather_turns := 5
@export var weather_rock_turns := 8
## The terrain's turns, counting the turn it starts; with a Terrain
## Extender held, `terrain_extender_turns`.
@export var terrain_turns := 5
@export var terrain_extender_turns := 8
## A terrain's moves (Electric on electric terrain…) of a grounded user,
## times this (the main games: 1.3; the reference: 1.5).
@export var terrain_boost := 1.3
## Moonlight and its kind give back this part of the max HP (x / y), with
## no weather, in harsh sunlight, in another weather.
@export var heal_weather_part := Vector2i(1, 2)
@export var heal_weather_sun_part := Vector2i(2, 3)
@export var heal_weather_other_part := Vector2i(1, 4)
## The items no move takes from their holder or gives it (Thief, Trick,
## Pluck), as the reference's.
@export var held_for_good: Array[String] = [
	"exp_share",
	"lucky_egg",
	"amulet_coin",
	"oak_s_letter",
	"gram_1",
	"gram_2",
	"gram_3",
	"prof_s_letter",
	"letter",
	"greet_mail",
	"favored_mail",
	"rsvp_mail",
	"thanks_mail",
	"inquiry_mail",
	"like_mail",
	"reply_mail",
	"bridge_mail_s",
	"bridge_mail_d",
	"bridge_mail_t",
	"bridge_mail_v",
	"bridge_mail_m"
]
## The items held for good by a species only (Giratina's Griseous Orb…),
## as the reference's.
@export var held_by_species: Dictionary[String, Array] = {
	"giratina": ["griseous_orb", "griseous_core"],
	"dialga": ["adamant_crystal"],
	"palkia": ["lustrous_globe"],
	"great_tusk": ["booster_energy"],
	"scream_tail": ["booster_energy"],
	"brute_bonnet": ["booster_energy"],
	"flutter_mane": ["booster_energy"],
	"slither_wing": ["booster_energy"],
	"sandy_shocks": ["booster_energy"],
	"roaring_moon": ["booster_energy"],
	"walking_wake": ["booster_energy"],
	"iron_treads": ["booster_energy"],
	"iron_bundle": ["booster_energy"],
	"iron_hands": ["booster_energy"],
	"iron_jugulis": ["booster_energy"],
	"iron_moth": ["booster_energy"],
	"iron_thorns": ["booster_energy"],
	"iron_valiant": ["booster_energy"],
	"iron_leaves": ["booster_energy"],
	"arceus":
	[
		"flame_plate",
		"splash_plate",
		"zap_plate",
		"meadow_plate",
		"icicle_plate",
		"fist_plate",
		"toxic_plate",
		"earth_plate",
		"sky_plate",
		"mind_plate",
		"insect_plate",
		"stone_plate",
		"spooky_plate",
		"draco_plate",
		"dread_plate",
		"iron_plate",
		"pixie_plate"
	],
	"genesect": ["shock_drive", "burn_drive", "chill_drive", "douse_drive"],
	"silvally":
	[
		"bug_memory",
		"dark_memory",
		"dragon_memory",
		"electric_memory",
		"fairy_memory",
		"fighting_memory",
		"fire_memory",
		"flying_memory",
		"ghost_memory",
		"grass_memory",
		"ground_memory",
		"ice_memory",
		"poison_memory",
		"psychic_memory",
		"rock_memory",
		"steel_memory",
		"water_memory"
	],
	"kyogre": ["blue_orb"],
	"groudon": ["red_orb"],
	"zacian": ["rusted_sword"],
	"zamazenta": ["rusted_shield"],
	"ogerpon": ["wellspring_mask", "hearthflame_mask", "cornerstone_mask"],
}
## The type each mask gives Ivy Cudgel, as the reference's.
@export var mask_types: Dictionary[String, String] = {
	"wellspring_mask": "water", "hearthflame_mask": "fire", "cornerstone_mask": "rock"
}
## The type each plate gives Judgment and its holder of Multitype, as the
## reference's.
@export var plate_types: Dictionary[String, String] = {
	"flame_plate": "fire",
	"splash_plate": "water",
	"zap_plate": "electric",
	"meadow_plate": "grass",
	"icicle_plate": "ice",
	"fist_plate": "fighting",
	"toxic_plate": "poison",
	"earth_plate": "ground",
	"sky_plate": "flying",
	"mind_plate": "psychic",
	"insect_plate": "bug",
	"stone_plate": "rock",
	"spooky_plate": "ghost",
	"draco_plate": "dragon",
	"iron_plate": "steel",
	"dread_plate": "dark",
	"pixie_plate": "fairy",
}
## The type each memory gives Multi-Attack and its holder of RKS System,
## as the reference's.
@export var memory_types: Dictionary[String, String] = {
	"fire_memory": "fire",
	"water_memory": "water",
	"electric_memory": "electric",
	"grass_memory": "grass",
	"ice_memory": "ice",
	"fighting_memory": "fighting",
	"poison_memory": "poison",
	"ground_memory": "ground",
	"flying_memory": "flying",
	"psychic_memory": "psychic",
	"bug_memory": "bug",
	"rock_memory": "rock",
	"ghost_memory": "ghost",
	"dragon_memory": "dragon",
	"steel_memory": "steel",
	"dark_memory": "dark",
	"fairy_memory": "fairy",
}
## The type each drive gives Techno Blast from Genesect, as the reference's.
@export var drive_types: Dictionary[String, String] = {
	"douse_drive": "water",
	"shock_drive": "electric",
	"burn_drive": "fire",
	"chill_drive": "ice",
}
## The moves calling another (design 41, batch 17): what Metronome, Assist,
## Sleep Talk, Me First, Copycat and Instruct never call, Nature Power's
## move by the place.
@export var calling: WgCallingConfig = WgCallingConfig.new()


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if random_min < 1 or random_max < random_min:
		problems.append(
			(
				(
					"random_min to random_max must be 1 or more and in order, "
					+ "got %d to %d; using 85 to 100"
				)
				% [random_min, random_max]
			)
		)
		random_min = 85
		random_max = 100
	if critical_rates.is_empty():
		problems.append("critical_rates must not be empty; using the main games'")
		critical_rates.assign([0, 4167, 12500, 50000, 100000])
	for name: String in ["poison_fraction", "burn_fraction", "toxic_fraction", "struggle_recoil"]:
		if int(get(name)) < 1:
			problems.append(
				"%s must be 1 or more, got %d; using its default" % [name, int(get(name))]
			)
			set(name, 4 if name == "struggle_recoil" else (16 if name == "toxic_fraction" else 8))
	if sleep_min < 1 or sleep_max < sleep_min:
		problems.append(
			(
				"sleep_min to sleep_max must be 1 or more and in order, got %d to %d; using 2 to 4"
				% [sleep_min, sleep_max]
			)
		)
		sleep_min = 2
		sleep_max = 4
	if confusion_min < 1 or confusion_max < confusion_min:
		problems.append(
			(
				(
					"confusion_min to confusion_max must be 1 or more and in "
					+ "order, got %d to %d; using 2 to 5"
				)
				% [confusion_min, confusion_max]
			)
		)
		confusion_min = 2
		confusion_max = 5
	if fast_factor <= 0.0:
		problems.append("fast_factor must be positive, got %s; using 4" % fast_factor)
		fast_factor = 4.0
	if message_seconds < 0.0:
		problems.append("message_seconds cannot be negative, got %s; using 2" % message_seconds)
		message_seconds = 2.0
	if payout.is_empty():
		problems.append("payout must not be empty; using the reference's")
		payout.assign([8, 16, 24, 36, 48, 64, 80, 100, 120])
	if critical_capture_counts.size() != critical_capture_factors.size():
		problems.append(
			(
				"critical_capture_counts and critical_capture_factors must "
				+ "be as long; using the reference's"
			)
		)
		critical_capture_counts.assign([31, 151, 301, 451, 601])
		critical_capture_factors.assign([0.5, 1.0, 1.5, 2.0, 2.5])
	if friendship_levels.size() < 3:
		problems.append(
			(
				"friendship_levels must give 3 numbers, got %d; using 5, 4, 3"
				% friendship_levels.size()
			)
		)
		friendship_levels.assign([5, 4, 3])
	if (
		multi_hit_counts.is_empty()
		or multi_hit_counts.any(func(count: int) -> bool: return count < 1)
	):
		problems.append("multi_hit_counts must give counts of 1 or more; using the main games'")
		multi_hit_counts.assign(MAIN_GAMES_MULTI_HIT)
	if rampage_turns.is_empty() or rampage_turns.any(func(turns: int) -> bool: return turns < 1):
		problems.append("rampage_turns must give turns of 1 or more; using 2 and 3")
		rampage_turns.assign([2, 3])
	if future_turns < 1:
		problems.append("future_turns must be 1 or more, got %d; using 3" % future_turns)
		future_turns = 3
	if protect_divisor < 1.0:
		problems.append("protect_divisor must be 1 or more, got %s; using 3" % protect_divisor)
		protect_divisor = 3.0
	if protect_row_most < 0:
		problems.append("protect_row_most must be 0 or more, got %d; using 6" % protect_row_most)
		protect_row_most = 6
	if spiky_shield_part < 1:
		problems.append("spiky_shield_part must be 1 or more, got %d; using 8" % spiky_shield_part)
		spiky_shield_part = 8
	if bind_turns.is_empty() or bind_turns.any(func(turns: int) -> bool: return turns < 1):
		problems.append("bind_turns must give turns of 1 or more; using 4 and 5")
		bind_turns.assign([4, 5])
	if bind_part < 1:
		problems.append("bind_part must be 1 or more, got %d; using 8" % bind_part)
		bind_part = 8
	if binding_band_part < 1:
		problems.append("binding_band_part must be 1 or more, got %d; using 6" % binding_band_part)
		binding_band_part = 6
	if grip_claw_turns < 1:
		problems.append("grip_claw_turns must be 1 or more, got %d; using 7" % grip_claw_turns)
		grip_claw_turns = 7
	if wall_turns < 1:
		problems.append("wall_turns must be 1 or more, got %d; using 5" % wall_turns)
		wall_turns = 5
	if light_clay_turns < 1:
		problems.append("light_clay_turns must be 1 or more, got %d; using 8" % light_clay_turns)
		light_clay_turns = 8
	if wall_factor < 0.0 or wall_factor > 1.0:
		problems.append("wall_factor must be from 0 to 1, got %s; using 0.5" % wall_factor)
		wall_factor = 0.5
	if double_wall_factor < 0.0 or double_wall_factor > 1.0:
		problems.append(
			"double_wall_factor must be from 0 to 1, got %s; using 2/3" % double_wall_factor
		)
		double_wall_factor = 2.0 / 3.0
	if sport_turns < 1:
		problems.append("sport_turns must be 1 or more, got %d; using 5" % sport_turns)
		sport_turns = 5
	if sport_factor < 0.0 or sport_factor > 1.0:
		problems.append("sport_factor must be from 0 to 1, got %s; using 1/3" % sport_factor)
		sport_factor = 1.0 / 3.0
	for turns: Array in [
		["weather_turns", 5],
		["weather_rock_turns", 8],
		["terrain_turns", 5],
		["terrain_extender_turns", 8],
	]:
		if int(get(turns[0])) < 1:
			problems.append(
				"%s must be 1 or more, got %d; using %d" % [turns[0], get(turns[0]), turns[1]]
			)
			set(turns[0], turns[1])
	for part: Array in [
		["heal_weather_part", Vector2i(1, 2)],
		["heal_weather_sun_part", Vector2i(2, 3)],
		["heal_weather_other_part", Vector2i(1, 4)],
	]:
		var value: Vector2i = get(part[0])
		if value.x < 1 or value.y < value.x:
			problems.append(
				"%s must be a part from 1/y to y/y, got %s; using %s" % [part[0], value, part[1]]
			)
			set(part[0], part[1])
	_check_factors(problems, "recoil", 4.0)
	_check_factors(problems, "drain", 2.0)
	return problems


## The factor `<kind>_factor` and those of `<kind>_factors` must be
## positive: they divide.
func _check_factors(problems: PackedStringArray, kind: String, default: float) -> void:
	if float(get(kind + "_factor")) <= 0.0:
		problems.append(
			"%s_factor must be positive, got %s; using %s" % [kind, get(kind + "_factor"), default]
		)
		set(kind + "_factor", default)
	var factors: Dictionary = get(kind + "_factors")
	for move: String in factors.keys():
		if float(factors[move]) <= 0.0:
			problems.append(
				"%s_factors' %s must be positive, got %s; dropped" % [kind, move, factors[move]]
			)
			factors.erase(move)
