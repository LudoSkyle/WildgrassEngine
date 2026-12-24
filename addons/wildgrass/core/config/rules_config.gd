## The rules that change from a generation of the main games to the next
## (feature 54). `generation` sets them all, here and in the other configs
## (`generations.gd`), under what a source or the game's own files give; at 0,
## the engine's own rules.
class_name WgRulesConfig
extends WgConfig

## Who gains the experience of a foe knocked out.
enum Sharing {
	## The engine's own: the whole party, less without the Exp. Share.
	PARTY,
	## Those that met the foe share it, half of it going to the holders of an
	## Exp. Share.
	SPLIT,
	## Each that met the foe gains it whole; with the Exp. Share in the bag,
	## the others half of it.
	WITH_ITEM,
	## Each that met the foe gains it whole, the others half of it.
	ALWAYS,
}
## The ball an egg comes in.
enum EggBall {
	## The mother's or Ditto's partner's; of one species, either parent's.
	EITHER,
	## The mother's; a Poké Ball without a female.
	MOTHER,
	POKE_BALL,
}

const _Generations := preload("res://addons/wildgrass/core/config/generations.gd")

## The generation whose rules the game follows, 4 to 9; 0: the engine's own.
@export var generation := 0
## Fields the generation leaves as the engine's: `battle.critical_factor`.
@export var keep: Array[String] = []

@export_group("Experience")
## Scaled by both levels, over 5 instead of 7; the `battle` config's
## `scaled_experience_flag` turns it on too.
@export var scaled_experience := false
## Times this for a trainer's Pokémon.
@export var trainer_experience := 1.5
## The `battle` config's `hard_experience_flag`, on, wins over it.
@export var experience_sharing: Sharing = Sharing.PARTY
## A Pokémon caught gives its experience and its EVs.
@export var caught_experience := true
## Times this over 200 of friendship; past the level it evolves at.
@export var friendship_experience := 1.2
@export var evolution_experience := 1.2

@export_group("Eggs and shiny Pokémon")
## Shiny once in this many, unless said otherwise; a wild Pokémon's is the
## `encounters` config's.
@export var shiny_rate := 4096
## How many values a Destiny Knot passes; 0: it changes nothing.
@export var destiny_knot_values := 5
## The chance in 100 an Everstone passes its holder's nature.
@export var everstone_chance := 100
## A hidden ability is passed with Ditto too, by either gender.
@export var hidden_ability_with_ditto := true
@export var egg_ball: EggBall = EggBall.EITHER

@export_group("Types and weather")
## Electric types can't be paralysed.
@export var electric_paralysis_immunity := true
## Powder moves, Effect Spore and Rage Powder do nothing to Grass types.
@export var grass_powder_immunity := true
## Nothing holds a Ghost type in, and it always runs away.
@export var ghosts_escape := true
## The weather an ability brings ends, as a move's; false: it never does.
@export var ability_weather_ends := true

@export_group("Held items")
## A gem's move, times this.
@export var gem_factor := 1.3
## Soul Dew: both special stats of Latios and Latias ×1.5; false: Latios's
## Dragon and Psychic moves ×1.2.
@export var soul_dew_stats := false
## Figy Berry and its kind: the part of the max HP given (3: a third), at
## this share of the max HP or less.
@export var flavor_berry_part := 3
@export_range(0.0, 1.0) var flavor_berry_at := 0.25

@export_group("Abilities")
## Snow Warning brings snow; false: hail.
@export var snow_warning_snow := false
## Protean and Libero act once each time their holder comes in.
@export var protean_once := false
## Battle Bond raises Attack, Special Attack and Speed, once a battle; false:
## it changes its holder's form.
@export var battle_bond_stats := false
## Intrepid Sword and Dauntless Shield act each time their holder comes in;
## false: once a battle.
@export var entry_stage_each_time := false
@export var transistor_factor := 1.3
## Disguise, broken, takes an eighth of the max HP.
@export var disguise_hurts := true
## Moody draws accuracy and evasion too.
@export var moody_accuracy := true
## Inner Focus, Oblivious, Own Tempo and Scrappy keep Intimidate out.
@export var intimidate_kept_out := true
## Rattled acts when Intimidate lowers its holder's Attack.
@export var rattled_by_intimidate := true
## Gale Wings acts at full HP only.
@export var gale_wings_full_hp := true
## Prankster's status moves do nothing to Dark types.
@export var prankster_dark_immunity := true
## Parental Bond's second blow, times this.
@export var parental_bond_factor := 0.25

@export_group("Balls")
## Each ball's rate when its rule is met: a Water or Bug type, a species
## caught, a cave or the night, fishing, the first turn, asleep.
@export var net_ball_rate := 3.0
@export var repeat_ball_rate := 3.0
@export var dusk_ball_rate := 3.5
@export var lure_ball_rate := 3.0
@export var quick_ball_rate := 5.0
@export var dream_ball_rate := 4.0
## The Timer Ball's, more each turn, up to ×4.
@export var timer_ball_step := 1229.0 / 4096.0
## The Heavy Ball: what it adds to the species' rate from each weight, in kg.
@export var heavy_ball_weights: Array[float] = [0.0, 204.8, 307.2, 409.6]
@export var heavy_ball_added: Array[int] = [-20, 20, 30, 40]


## The fields the generation gives the config `config_name`; none at 0.
func fields_of(config_name: StringName) -> Dictionary:
	return _Generations.fields_of(config_name, generation, keep)


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if generation != 0 and (generation < _Generations.FIRST or generation > _Generations.LAST):
		problems.append(
			(
				"generation must be %d to %d, or 0, got %d; using 0"
				% [_Generations.FIRST, _Generations.LAST, generation]
			)
		)
		generation = 0
	for path: String in keep:
		if not _Generations.has(path):
			problems.append("keep: no generation changes '%s'" % path)
	if shiny_rate < 1:
		problems.append("shiny_rate must be 1 or more, got %d; using 4096" % shiny_rate)
		shiny_rate = 4096
	if destiny_knot_values < 0 or destiny_knot_values > 6:
		problems.append("destiny_knot_values must be 0 to 6, got %d; using 5" % destiny_knot_values)
		destiny_knot_values = 5
	if flavor_berry_part < 1:
		problems.append("flavor_berry_part must be 1 or more, got %d; using 3" % flavor_berry_part)
		flavor_berry_part = 3
	if heavy_ball_weights.size() != heavy_ball_added.size():
		problems.append(
			"heavy_ball_weights and heavy_ball_added must be as long; using the engine's"
		)
		heavy_ball_weights.assign([0.0, 204.8, 307.2, 409.6])
		heavy_ball_added.assign([-20, 20, 30, 40])
	return problems
