## What the summary's Memo says of a Pokémon (feature 26), every look's:
## when and where it was met, at which level; for an egg, how close it is
## to hatching, as the reference's egg watch. Holds nothing.
extends RefCounted


## When and where it was caught, at which level.
static func met(screen: WgSummaryScreen) -> String:
	var pokemon := screen.pokemon
	var day := Time.get_datetime_dict_from_unix_time(
		pokemon.caught_at + Time.get_time_zone_from_system().get("bias", 0) * 60
	)
	var zone: WgZone = (
		screen.zones.find(pokemon.caught_in)
		if screen.zones != null and not pokemon.caught_in.is_empty()
		else null
	)
	var values := {
		"day": "%02d" % day["day"],
		"month": "%02d" % day["month"],
		"year": "%04d" % day["year"],
		"level": pokemon.caught_level,
		"zone": screen._label(zone.name) if zone != null else "",
	}
	return screen._label(screen.texts_used["met"], values)


## How close an egg is to hatching, as the reference's egg watch.
static func egg_watch(screen: WgSummaryScreen) -> String:
	var left := screen.pokemon.steps_left
	return screen._word(
		(
			"egg_long"
			if left > 10240
			else ("egg_far" if left > 2560 else ("egg_close" if left > 1280 else "egg_soon"))
		)
	)
