## Studio's words for events' scripts that open the party screen (feature
## 25): to choose a Pokémon or a team, and to fuse or separate one; and
## that grow its Pokémon. The script context extends it, its own file being
## full. The Studio layer's;
## nothing of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_overlay_words.gd"

const _StudioActors := preload("res://addons/wildgrass/studio/studio_actors.gd")


## Opens the party screen as Studio's `call_party_menu` (feature 25):
## `:map` (or none) to choose a Pokémon, its index into variable `id_var`
## (-1: none), `extend_data` `{move = …}` noting who can learn that move
## (`WgPartyService.choose()`'s options); `:select` for a team of variable
## 6's count, `extend_data` the species that can't enter (ids or numbers),
## the team in `$game_temp`, -1 into `id_var`; `:menu` as from the menu;
## `:absofusion`, `extend_data` `[species, [species fused into it, …]]`,
## and `:separate`, `extend_data` the species, as the party screen's `fuse`
## and `separate` modes, -1 into `id_var`; `:item` to use the item
## `extend_data` (its id or Studio's number) on a Pokémon, `:hold` to give
## it one to hold, the Pokémon's index into `id_var` (-1: none); any other
## mode as `:menu`, as the reference's. `shown`, an array of 1 to 6 Pokémon,
## is shown in place of the player's party by `:map`, `:select`, `:item` and
## `:hold`, the index among them; any other mode shows the player's,
## logged. Then two ticks' wait, as the reference.
func call_party_menu(
	id_var: Variant = 43, shown: Variant = null, mode: Variant = &"map", extend_data: Variant = null
) -> void:
	var asked := StringName(str(mode)) if mode != null else &"map"
	var others := _others(shown, asked)
	var chosen := -1
	match asked:
		&"map":
			var given := {"mode": &"choose"}.merged(others)
			if extend_data is Dictionary:
				given.merge(extend_data as Dictionary)
			chosen = await party.choose(given)
		&"item", &"hold":
			var events := _events()
			var item := _StudioBag.new(events.bag, events.items, events.story).item_id(extend_data)
			var given := {"mode": &"use" if asked == &"item" else &"give", "item": item}
			chosen = await party.choose(given.merged(others))
		&"select":
			var given := {
				"mode": &"team", "count": int(gv(6)), "excluded": _species_ids(extend_data)
			}
			await party.choose(given.merged(others))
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
			await party.choose({"mode": &"menu"})
	set_gv(int(id_var), chosen)
	wait_after(2.0 / 60.0)


func appel_menu_equipe(
	id_var: Variant = 43, shown: Variant = null, mode: Variant = &"map", extend_data: Variant = null
) -> void:
	await call_party_menu(id_var, shown, mode, extend_data)


## Takes the first `counter` Pokémon of species `id` (a symbol or Studio's
## number) out of the party (`withdraw_pokemon`), eggs included, as the
## reference's.
func withdraw_pokemon(id: Variant, counter := 1) -> void:
	if party == null:
		return
	var species := _species_id(id)
	var left := counter
	var index := 0
	while left > 0 and index < party.size():
		if party.at(index).species == species:
			party.remove(index)
			left -= 1
		else:
			index += 1


## `withdraw_pokemon`, by its French name.
func retirer_pokemon(id: Variant, counter := 1) -> void:
	withdraw_pokemon(id, counter)


## Takes the party's Pokémon at `index` out (`withdraw_pokemon_at`), -1 the
## last; Studio's view of it, null if none.
func withdraw_pokemon_at(index: int) -> _StudioActors._StudioPokemon:
	if party == null:
		return null
	var taken := party.remove(index + party.size() if index < 0 else index)
	if taken == null:
		return null
	return _StudioActors._StudioPokemon.new(taken, _events().texts, party)


## `withdraw_pokemon_at`, by its French name.
func retirer_pokemon_index(index: int) -> _StudioActors._StudioPokemon:
	return withdraw_pokemon_at(index)


## The reference's `give_exp`: the party's Pokémon `index` (held within the
## party) gains `amount` experience, a level at a time, each level said
## and its moves taught, then whether it evolves (`give_experience`).
## `options`, Ruby's keyword `force_evolution`: its evolution not
## cancelled. Nothing for an egg or one at the level limit.
func give_exp(index: int, amount: int, options := {}) -> void:
	var found := _growing(clampi(index, 0, party.size() - 1) if party != null else index)
	if found != null:
		await party.give_experience(
			found, amount, bool(_Character._option(options, "force_evolution", false))
		)


## `give_exp()` for each of the party's Pokémon.
func give_exp_all(amount: int, options := {}) -> void:
	for index in party.size() if party != null else 0:
		await give_exp(index, amount, options)


## The reference's `give_level`: the party's Pokémon `index` grows by
## `amount` levels, as a Rare Candy grows it, its stats shown (`grow`):
## the reference's says each level without them. `options` as
## `give_exp()`'s. Nothing for an egg or one at the level limit; no
## Pokémon there: logged.
func give_level(index: int, amount: int, options := {}) -> void:
	var found := _growing(index)
	if found != null:
		await party.grow(found, amount, bool(_Character._option(options, "force_evolution", false)))


## `give_level()` for each of the party's Pokémon.
func give_level_all(amount: int, options := {}) -> void:
	for index in party.size() if party != null else 0:
		await give_level(index, amount, options)


## `shown`, the Pokémon `call_party_menu` is given, as `choose()`'s option;
## none for the player's party. Logged, none too, in a mode that changes the
## party shown, and for anything else than 1 to 6 Pokémon.
func _others(shown: Variant, asked: StringName) -> Dictionary:
	if shown == null or shown is _StudioActors:
		return {}
	var listed: Array[WgPokemon] = []
	for each: Variant in shown if shown is Array else []:
		listed.append(_ready(each))
	var size := listed.size()
	if asked not in [&"map", &"select", &"item", &"hold"] or size < 1 or size > 6 or null in listed:
		_unsupported("the party screen showing another party than the player's")
		return {}
	return {"pokemon": listed}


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


## The party's Pokémon `index` if it may grow: null for an egg or one at
## the level limit; none there, logged.
func _growing(index: int) -> WgPokemon:
	var found: WgPokemon = party.at(index) if party != null else null
	if found == null:
		_events().log.error(&"events", "growing: no Pokémon %d" % index)
		return null
	return null if found.is_egg() or found.experience_to_next() == 0 else found
