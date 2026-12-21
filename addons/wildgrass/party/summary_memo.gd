## What the summary's Memo says of a Pokémon (feature 26), every look's:
## when and where it was met, at which level, and when and where its egg
## was got if it hatched from one; for an egg, how and where it was got,
## then how close it is to hatching, as the reference's egg watch. Holds
## nothing.
extends RefCounted

## An egg hatching after so many steps or more is said a very mysterious
## one, as the reference's.
const LONG_HATCH := 10240


## When and where it was caught, at which level; hatched from an egg
## (`egg_how`), when and where the egg was got too, received or found.
## Why: better than the reference, which says the egg only for an egg
## given by a script or the daycare.
static func met(screen: WgSummaryScreen) -> String:
	var pokemon := screen.pokemon
	var text := "met"
	if not pokemon.egg_how.is_empty():
		text = "hatched_found" if pokemon.egg_how == &"found" else "hatched_received"
	var egg_at := pokemon.egg_at if pokemon.egg_at > 0 else pokemon.caught_at
	return screen._label(screen.texts_used[text], _values(screen, pokemon.caught_at, egg_at))


## An egg's memo: when and where it was received or found, a very
## mysterious one if its form hatches after `LONG_HATCH` steps or more,
## then a line break and its egg watch (`egg_watch()`).
static func egg(screen: WgSummaryScreen) -> String:
	var pokemon := screen.pokemon
	var form := pokemon.form_data()
	var text := "egg_found" if pokemon.egg_how == &"found" else "egg_received"
	if form != null and form.hatch_steps >= LONG_HATCH:
		text += "_long"
	var at := pokemon.egg_at if pokemon.egg_at > 0 else int(Time.get_unix_time_from_system())
	return (
		screen._label(screen.texts_used[text], _values(screen, at, at)) + "\n" + egg_watch(screen)
	)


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


## The memo's values: the day it was met (`day`, `month`, `year`) at
## `met_at`, its egg's (`egg_day`…) at `egg_at`, its `level`, the `zone`
## it was caught in, the `egg_zone` its egg was got in.
static func _values(screen: WgSummaryScreen, met_at: int, egg_at: int) -> Dictionary:
	var pokemon := screen.pokemon
	var values := {
		"level": pokemon.caught_level,
		"zone": _zone_name(screen, pokemon.caught_in),
		"egg_zone": _zone_name(screen, pokemon.egg_in),
	}
	for prefix: String in ["", "egg_"]:
		var day := Time.get_datetime_dict_from_unix_time(
			(
				(met_at if prefix.is_empty() else egg_at)
				+ Time.get_time_zone_from_system().get("bias", 0) * 60
			)
		)
		values[prefix + "day"] = "%02d" % day["day"]
		values[prefix + "month"] = "%02d" % day["month"]
		values[prefix + "year"] = "%04d" % day["year"]
	return values


static func _zone_name(screen: WgSummaryScreen, id: StringName) -> String:
	var zone: WgZone = screen.zones.find(id) if screen.zones != null and not id.is_empty() else null
	return screen._label(zone.name) if zone != null else ""
