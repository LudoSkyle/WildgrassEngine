## Studio's words for events' scripts that open the party screen (feature
## 25): to choose a Pokémon or a team, and to fuse or separate one. The
## script context extends it, its own file being full. The Studio layer's;
## nothing of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_overlay_words.gd"

const _StudioActors := preload("res://addons/wildgrass/studio/studio_actors.gd")


## Opens the party screen as Studio's `call_party_menu` (feature 25): `:map`
## (or none) to choose a Pokémon, its index into variable `id_var` (-1:
## none); `:select` for a team of variable 6's count, `extend_data` the
## species that can't enter (ids or numbers), the team in `$game_temp`, -1
## into `id_var`; `:menu` as from the menu; `:absofusion`, `extend_data`
## `[species, [species fused into it, …]]`, and `:separate`, `extend_data`
## the species, as the party screen's `fuse` and `separate` modes, -1 into
## `id_var`. Another party than the player's shows the player's; the other
## modes are not handled yet. Then two ticks' wait, as the reference.
func call_party_menu(
	id_var: Variant = 43, shown: Variant = null, mode: Variant = &"map", extend_data: Variant = null
) -> void:
	if shown != null and not shown is _StudioActors:
		_unsupported("the party screen showing another party than the player's")
	var asked := StringName(str(mode)) if mode != null else &"map"
	var chosen := -1
	match asked:
		&"map":
			chosen = await party.choose({"mode": &"choose"})
		&"menu":
			await party.choose({"mode": &"menu"})
		&"select":
			await party.choose(
				{"mode": &"team", "count": int(gv(6)), "excluded": _species_ids(extend_data)}
			)
		&"absofusion":
			var given: Array = extend_data if extend_data is Array else []
			var options := {
				"mode": &"fuse",
				"base": _species_id(given[0] if given.size() > 0 else null),
				"partners": _species_ids(given[1] if given.size() > 1 else null),
			}
			await party.choose(options)
		&"separate":
			await party.choose({"mode": &"separate", "base": _species_id(extend_data)})
		_:
			_unsupported("the party screen's mode %s" % asked)
	set_gv(int(id_var), chosen)
	wait_after(2.0 / 60.0)


## `listed` (species ids or Studio's numbers) as species ids.
func _species_ids(listed: Variant) -> Array[StringName]:
	var ids: Array[StringName] = []
	if not listed is Array:
		return ids
	var species: WgSpeciesService = _events().species
	for entry: Variant in listed:
		if entry is int and species != null:
			var found: WgSpecies = species.of_number(entry)
			if found != null:
				ids.append(found.id)
		else:
			ids.append(StringName(str(entry)))
	return ids


## `entry` (a species id or Studio's number) as a species id; empty if
## none.
func _species_id(entry: Variant) -> StringName:
	var ids := _species_ids([entry] if entry != null else [])
	return ids[0] if not ids.is_empty() else &""
