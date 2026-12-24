## The items strengthening their holder's moves (feature 33), as the
## reference's: × 1.2 in power for a move of the item's type (the incenses,
## the type items, Poison Barb, the plates by the type the config gives
## them for Judgment), × 1.1 for a move of the item's category (Muscle
## Band, Wise Glasses), × 1.2 for a move of the orb's two types used by its
## one species (Adamant, Lustrous and Griseous Orbs, Soul Dew; Adamant
## Crystal, Lustrous Globe and Griseous Core), × 1.2 for any move of an
## Ogerpon holding a mask, × 1.1 for a punching move (Punching Glove, whose
## punches touch nothing: `makes_contact()` of `battle_field.gd`). The type
## played counts (Liquid Voice's, Weather Ball's); the reference reads the
## move's own.
##
## Soul Dew strengthens Latios only, as the reference's: it registers the
## item twice, Latias then Latios, and the second replaces the first.
extends WgItemEffect

## Each item's type.
const TYPES: Dictionary[StringName, StringName] = {
	&"sea_incense": &"water",
	&"odd_incense": &"psychic",
	&"rock_incense": &"rock",
	&"wave_incense": &"water",
	&"rose_incense": &"grass",
	&"silk_scarf": &"normal",
	&"charcoal": &"fire",
	&"mystic_water": &"water",
	&"magnet": &"electric",
	&"miracle_seed": &"grass",
	&"never_melt_ice": &"ice",
	&"black_belt": &"fighting",
	&"sharp_beak": &"flying",
	&"poison_barb": &"poison",
	&"soft_sand": &"ground",
	&"twisted_spoon": &"psychic",
	&"silver_powder": &"bug",
	&"hard_stone": &"rock",
	&"spell_tag": &"ghost",
	&"dragon_fang": &"dragon",
	&"black_glasses": &"dark",
	&"metal_coat": &"steel",
	&"fairy_feather": &"fairy",
}
## Each item's category.
const CATEGORIES: Dictionary[StringName, WgMove.Category] = {
	&"muscle_band": WgMove.Category.PHYSICAL,
	&"wise_glasses": WgMove.Category.SPECIAL,
}
## Each orb's species, then its two types.
const ORBS: Dictionary[StringName, Array] = {
	&"adamant_orb": [&"dialga", &"dragon", &"steel"],
	&"lustrous_orb": [&"palkia", &"dragon", &"water"],
	&"griseous_orb": [&"giratina", &"dragon", &"ghost"],
	&"adamant_crystal": [&"dialga", &"dragon", &"steel"],
	&"lustrous_globe": [&"palkia", &"dragon", &"water"],
	&"griseous_core": [&"giratina", &"dragon", &"ghost"],
	&"soul_dew": [&"latios", &"dragon", &"psychic"],
}
## The masks, strengthening every move of the species that wears them.
const MASKS: Array[StringName] = [&"wellspring_mask", &"hearthflame_mask", &"cornerstone_mask"]
const MASKED := &"ogerpon"
## The item strengthening the punching moves, times `CATEGORY_FACTOR`.
const PUNCHING := &"punching_glove"
## The power, times this for a type, an orb or a mask.
const FACTOR := 1.2
## The power, times this for a category.
const CATEGORY_FACTOR := 1.1
## With the `rules` config's `soul_dew_stats`: its species, their stats,
## times `SOUL_DEW_FACTOR`.
const SOUL_DEW := &"soul_dew"
const SOUL_DEW_SPECIES: Array[StringName] = [&"latios", &"latias"]
const SOUL_DEW_STATS: Array[StringName] = [&"special_attack", &"special_defense"]
const SOUL_DEW_FACTOR := 1.5


func base_power_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _power: int) -> float:
	if user != holder:
		return 1.0
	if name in CATEGORIES:
		return CATEGORY_FACTOR if CATEGORIES[name] == move.category else 1.0
	if name == PUNCHING:
		return CATEGORY_FACTOR if move.has_flag(&"punch") else 1.0
	if name in MASKS:
		return FACTOR if user.pokemon.species == MASKED else 1.0
	if name in ORBS:
		var orb := ORBS[name]
		var strengthened: bool = user.pokemon.species == orb[0] and move.type in orb.slice(1)
		if name == SOUL_DEW and current_battle.rules.soul_dew_stats:
			strengthened = false
		return FACTOR if strengthened else 1.0
	var type := _type()
	return FACTOR if not type.is_empty() and type == move.type else 1.0


func stat_modifier(stat: StringName) -> float:
	if name != SOUL_DEW or not current_battle.rules.soul_dew_stats:
		return 1.0
	var raised := stat in SOUL_DEW_STATS and holder.pokemon.species in SOUL_DEW_SPECIES
	return SOUL_DEW_FACTOR if raised else 1.0


## The item's type: its own, else the one the config gives the plate
## (none: empty).
func _type() -> StringName:
	if name in TYPES:
		return TYPES[name]
	return StringName(current_battle.config.plate_types.get(String(name), ""))
