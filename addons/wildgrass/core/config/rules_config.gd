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
	return problems
