## The `encounters` config.
class_name WgEncountersConfig
extends WgConfig

## A wild Pokémon is shiny once in this many, unless its entry says otherwise.
@export var shiny_rate := 4096

## What the lead (the party's first Pokémon not fainted, not an egg) changes
## (feature 31), as the reference's.
@export_group("The lead")
## Its ability -> the steps' factor: below 1, more often; or `{factor,
## weather}`, only in that weather shown.
@export var frequency_abilities: Dictionary = {
	"no_guard": 0.5,
	"illuminate": 0.5,
	"arena_trap": 0.5,
	"white_smoke": 2.0,
	"quick_feet": 2.0,
	"stench": 2.0,
	"snow_cloak": {"factor": 2.0, "weather": "snow"},
	"sand_veil": {"factor": 2.0, "weather": "sandstorm"},
}
## Its held item -> the steps' factor.
@export var frequency_items: Dictionary = {"cleanse_tag": 1.5, "pure_incense": 1.5}
## Its ability -> a type whose wild Pokémon come out more (`favour`).
@export var type_abilities: Dictionary = {
	"magnet_pull": "steel",
	"static": "electric",
	"lightning_rod": "electric",
	"flash_fire": "fire",
	"storm_drain": "water",
	"harvest": "grass",
}
## Its abilities making the other gender come out more (`favour`).
@export var gender_abilities: Array[String] = ["cute_charm"]
## A favoured wild Pokémon's weight, times this.
@export var favour := 1.5
## Its abilities bringing them out at their highest level half the time.
@export var max_level_abilities: Array[String] = ["hustle", "pressure", "vital_spirit"]
## Its abilities giving them its nature half the time.
@export var nature_abilities: Array[String] = ["synchronize"]
## Its abilities scaring off half of those `scare_levels` below it.
@export var scare_abilities: Array[String] = ["keen_eye", "intimidate"]
@export var scare_levels := 5
## Its abilities giving wild Pokémon a better chance of holding an item:
## each chance of their species' held items up to `item_low_chance`, times
## `item_low_factor`; above it, times `item_factor` (5 % is 20 %, 50 % is
## 60 %), as the reference's.
@export var item_abilities: Array[String] = ["compound_eyes", "super_luck"]
@export var item_low_chance := 10.0
@export var item_low_factor := 4.0
@export var item_factor := 1.2

## Fishing (feature 31), as the reference's.
@export_group("Rods")
## Each rod's chance of a bite, in percent.
@export var rod_bites: Dictionary = {"old_rod": 30.0, "good_rod": 45.0, "super_rod": 60.0}
## The lead's abilities that make bites likelier: times `bite_favour`.
@export var bite_abilities: Array[String] = ["sticky_hold", "suction_cups"]
@export var bite_favour := 1.5

## The Poké Radar (`Wildgrass.encounters.radar`), as Platinum's.
@export_group("Poké Radar")
## The steps that charge its battery once used; 0: it is always full.
@export var radar_steps := 50
## The terrains whose cells rustle: a tile's `encounter`.
@export var radar_terrains: Array[String] = ["grass", "tall_grass"]
## In a chain, the chance in 100 that a patch keeps it, by how far it is:
## one cell, two… As many patches at most.
@export var radar_rates: Array[float] = [28.0, 48.0, 68.0, 88.0]
## What a catch adds to them for the patches that rustle after it.
@export var radar_catch_bonus := 10.0
## A patch keeping a chain shines once in `radar_shiny_from`, less
## `radar_shiny_step` for each Pokémon chained, `radar_chain_max` at most.
@export var radar_shiny_from := 8200
@export var radar_shiny_step := 200
@export var radar_chain_max := 40
## Farther than this from every patch, in columns or rows, they are left
## behind: the chain ends.
@export var radar_reach := Vector2i(10, 7)
## True: the chain is shown at the top left of the map.
@export var show_radar_chain := false

## The honey trees (feature 42, `Wildgrass.honey_trees`), as the reference's.
@export_group("Honey trees")
## How many trees, numbered from 0.
@export var honey_tree_count := 21
## The Pokémon of each column, by their index drawn: column 0 none; 1 and 2
## the trees', 3 the Munchlax trees' last. Platinum's.
@export var honey_tree_pokemon: Array = [
	[],
	["combee", "wurmple", "burmy", "cherubi", "aipom", "aipom"],
	["burmy", "cherubi", "combee", "aipom", "aipom", "heracross"],
	["munchlax", "munchlax", "munchlax", "munchlax", "munchlax", "munchlax"],
]
## The lowest and highest levels of their Pokémon.
@export var honey_tree_levels := Vector2i(5, 15)
## Seconds of the player's clock after the honey before its Pokémon can be
## fought; and before it leaves with the honey.
@export var honey_tree_wait := 21540
@export var honey_tree_leave := 86340
## The item slathered.
@export var honey_item := "honey"


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if shiny_rate < 1:
		problems.append("shiny_rate must be 1 or more, got %d; using 4096" % shiny_rate)
		shiny_rate = 4096
	if honey_tree_levels.x < 1 or honey_tree_levels.y < honey_tree_levels.x:
		problems.append("honey_tree_levels must be 1 or more, low to high; using 5 to 15")
		honey_tree_levels = Vector2i(5, 15)
	if radar_steps < 0:
		problems.append("radar_steps must be 0 or more, got %d; using 50" % radar_steps)
		radar_steps = 50
	if radar_chain_max < 0 or radar_shiny_from - radar_shiny_step * radar_chain_max < 1:
		problems.append(
			(
				"radar_shiny_from less radar_shiny_step × radar_chain_max must be 1 or more; "
				+ "using 8200, 200 and 40"
			)
		)
		radar_shiny_from = 8200
		radar_shiny_step = 200
		radar_chain_max = 40
	return problems
