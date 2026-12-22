## The line of followers behind the traveller: people first, in the order
## added, then the Pokémon, then `guests`. Each follows the one before it, the first the
## traveller. The line never goes with a map.
class_name WgFollowersService
extends RefCounted

## Someone joined or left the line.
signal line_changed

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")
const _Walkers := preload("res://addons/wildgrass/walking/walkers.gd")
const _SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")
const _EvolutionConditions := preload("res://addons/wildgrass/party/evolution_conditions.gd")

## A project setting naming the scene of the line's Pokémon.
const POKEMON_SCENE_SETTING := "wildgrass/followers/pokemon_scene"
## The engine's Pokémon walks at 6 frames a second: a drawing a third of a
## second.
const POKEMON_FPS := 6.0

## The line, the first behind the traveller.
var line: Array[WgFollower]:
	get:
		var found: Array[WgFollower] = []
		for follower: Variant in _people + _pokemon + _guests:
			if is_instance_valid(follower):
				found.append(follower)
		return found
## False: no one follows. Turned on, the line comes back on the
## traveller's cell, hidden; on a map outside, the first one cell behind it,
## shown, as the reference's (`followers_placed` says, with `shown`).
var enabled := true:
	set(value):
		if enabled == value:
			return
		enabled = value
		_put_back()
		if is_shown():
			var how := &"behind" if maps.current.outside else &"waiting"
			how = StringName(hooks.filter(&"followers_placed", how, [maps.current, &"shown"]))
			if how == &"behind":
				_place_behind((maps.traveller as WgWalker).facing)

@warning_ignore("shadowed_global_identifier") var log: _Log
var hooks: _Hooks
var maps: _Maps
var walkers: _Walkers
var species: _SpeciesData
## The scene of the line's Pokémon, a WgFollower; empty: the engine's, made
## in code. The project setting `wildgrass/followers/pokemon_scene` sets it.
var pokemon_scene := ""
## True: the line's Pokémon are the party's (`followed()`), followed again
## each time the party changes (`watch_party()`). Off by default; kept by
## the save.
var follow_party := false:
	set(value):
		if follow_party == value:
			return
		follow_party = value
		_follow_from_party()
## With `follow_party`: how many of the party follow, the first alive and
## not eggs, in the party's order; 0: none. 1 by default; kept by the save.
var pokemon_count := 1:
	set(value):
		value = maxi(0, value)
		if pokemon_count == value:
			return
		pokemon_count = value
		_follow_from_party()
## With `follow_party` and `follow_chosen`: the one of the party that
## follows alone, or null. Kept while it is fainted or out of the party,
## when it does not follow; kept by the save (its place in the party).
var chosen: WgPokemon:
	set(value):
		if chosen == value:
			return
		chosen = value
		_follow_from_party()
## With `follow_party`: true, only `chosen` follows, not the first
## `pokemon_count`. Off by default; kept by the save.
var follow_chosen := false:
	set(value):
		if follow_chosen == value:
			return
		follow_chosen = value
		_follow_from_party()
## Pokémon following after the party's, in line: someone else's (a partner's
## team). Those fainted or eggs do not follow. Not saved: who sets them sets
## them again.
var guests: Array[WgPokemon] = []:
	set(value):
		guests = value
		_follow_guests()
## True: the line stays where it is as the traveller walks, and looks as it
## did, a script moving its followers; a warp still places it. No longer,
## each stays until its leader's next step. Not saved.
var held := false:
	set(value):
		if held == value:
			return
		held = value
		for follower: WgFollower in line:
			follower.held = value
		_follow_from_party()
		_follow_guests()
## The line's first Pokémon, or null.
var pokemon: WgFollower:
	get:
		return _pokemon[0] if not _pokemon.is_empty() and is_instance_valid(_pokemon[0]) else null

var _people: Array[WgFollower] = []
## The party watched, held weakly: it outlives no one.
var _party: WeakRef
## The Pokémon following, in line.
var _pokemon: Array[WgFollower] = []
## Those showing `guests`, in line.
var _guests: Array[WgFollower] = []
## As the screen was covered for a warp or a reload: whether the map was
## outside, and each follower's place, [offset from the traveller's cell,
## facing].
var _was_outside := false
var _places: Dictionary[WgFollower, Array] = {}
## True from a warp's arrival, where the line was placed, to its
## `map_changed`.
var _arrived := false


func _init(
	logger: _Log,
	hook_registry: _Hooks,
	maps_service: _Maps,
	walkers_service: _Walkers,
	species_data: _SpeciesData
) -> void:
	log = logger
	hooks = hook_registry
	maps = maps_service
	walkers = walkers_service
	species = species_data
	pokemon_scene = str(ProjectSettings.get_setting(POKEMON_SCENE_SETTING, ""))
	hooks.add(&"map_leaving", &"wildgrass_followers", _on_map_leaving)
	maps.map_changed.connect(_on_map_changed)
	maps.covered.connect(_on_covered)
	maps.traveller_arrived.connect(_on_traveller_arrived)
	maps.cleared.connect(_take_out)
	walkers.led_changed.connect(_relink.unbind(1))


## Out of the tree (back at the title, off a map), nothing else would free
## the line. No method of this object can run here.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for follower: Variant in _people + _pokemon + _guests:
			if is_instance_valid(follower) and (follower as Node).get_parent() == null:
				(follower as Node).free()


## Puts `follower` in line, after the people already there, before the
## Pokémon. It waits on the traveller's cell, hidden; the others walk on.
func add(follower: WgFollower) -> void:
	if follower == null or line.has(follower):
		return
	_people.append(follower)
	_joined(follower)


## Takes `follower` out of the line and off the map, its step ended and
## shown; it is not freed. One freed leaves the line by itself.
func remove(follower: WgFollower) -> void:
	if follower == null or not line.has(follower):
		return
	_people.erase(follower)
	_pokemon.erase(follower)
	_guests.erase(follower)
	_leave(follower)
	_relink()
	line_changed.emit()


## The line's follower at `index`, the first behind the traveller at 0;
## null if there is none.
func at(index: int) -> WgFollower:
	var found := line
	return found[index] if index >= 0 and index < found.size() else null


## With `follow_party`, the party's Pokémon that follow, in line: `chosen`
## alone with `follow_chosen` (none if it is fainted, an egg or out of the
## party), else the first `pokemon_count` alive and not eggs. Empty without
## `follow_party`.
func followed() -> Array[WgPokemon]:
	# Better than the reference: it counts the first alive, where the
	# reference's takes the first places and drops the fainted, so a fainted
	# lead does not hide the line.
	var found: Array[WgPokemon] = []
	var party: WgPartyService = _party.get_ref() if _party != null else null
	if not follow_party or party == null:
		return found
	if follow_chosen:
		if chosen != null and chosen.is_alive() and party.all().has(chosen):
			found.append(chosen)
		return found
	return party.alive(pokemon_count)


## A step of the traveller ended (`traveller_stepped`), counted or not, as
## the reference's (scripted steps and slides too, not jumps): with
## `enabled`, each of `followed()` whose evolution counts steps (a `steps`
## condition, `evolution_conditions.gd`) adds 1 to its `evolution_count`.
func step(_counted := true) -> void:
	# As the reference's, unlike its other counts of steps: no script running
	# or message shown is asked for.
	var party: WgPartyService = _party.get_ref() if _party != null else null
	if not enabled or party == null:
		return
	for member: WgPokemon in followed():
		if _EvolutionConditions.counts(member, &"steps", party.config()):
			member.evolution_count += 1


## Puts `species_id`'s Pokémon at the end of the line, in place of those
## following; null, logged and nobody following for an unknown species or
## one with no `character` picture.
func follow_pokemon(
	species_id: StringName, form := 0, shiny := false, female := false
) -> WgFollower:
	stop_pokemon()
	return _add_pokemon(_pokemon, species_id, form, shiny, female)


## Puts a Pokémon at the end of `row` (`_pokemon` or `_guests`).
func _add_pokemon(
	row: Array[WgFollower], species_id: StringName, form: int, shiny: bool, female: bool
) -> WgFollower:
	var species_form := species.form(species_id, form) if species.has(species_id) else null
	if species_form == null:
		log.error(&"followers", "no species '%s' to follow" % species_id)
		return null
	var follower := _make_pokemon()
	if follower == null:
		return null
	if not follower._dress(species_form, shiny, female):
		log.error(&"followers", "'%s' has no character picture to follow with" % species_id)
		follower.free()
		return null
	follower.species = species_id
	follower.form = species_form.form
	follower.shiny = shiny
	follower.female = female
	row.append(follower)
	_joined(follower)
	return follower


## Watches `party` (the party service) for `follow_party`.
func watch_party(party: WgPartyService) -> void:
	_party = weakref(party)
	party.connect(&"changed", _follow_from_party)
	_follow_from_party()


## No Pokémon follows any more.
func stop_pokemon() -> void:
	_stop_from(_pokemon, 0)


## The Pokémon of `row` from `index` on leave the line, freed.
func _stop_from(row: Array[WgFollower], index: int) -> void:
	var leaving := row.slice(index)
	row.resize(mini(index, row.size()))
	var left := false
	for following: Variant in leaving:
		if is_instance_valid(following):
			_leave(following)
			(following as WgFollower).free()
			left = true
	if not left:
		return
	_relink()
	line_changed.emit()


## The scene of `pokemon_scene`, else the engine's: a WgFollower with a
## WgCharacterSprite, always stepping, leaving no prints in sand.
func _make_pokemon() -> WgFollower:
	if not pokemon_scene.is_empty():
		var packed := (
			load(pokemon_scene) as PackedScene if ResourceLoader.exists(pokemon_scene) else null
		)
		var made := packed.instantiate() if packed != null else null
		if made is WgFollower:
			return made
		if made != null:
			made.free()
		log.error(
			&"followers",
			(
				"%s must be a scene whose root is a WgFollower, got '%s'"
				% [POKEMON_SCENE_SETTING, pokemon_scene]
			)
		)
		return null
	var follower := WgFollower.new()
	follower.name = "Pokemon"
	follower.always_stepping = true
	follower.prints = false
	var drawn := WgCharacterSprite.new()
	drawn.name = "Sprite"
	drawn.fps = POKEMON_FPS
	follower.add_child(drawn)
	return follower


## The `followers` part of a saved game: `enabled`, the Pokémon, and the
## people's scenes in order. Where they stand is not saved.
func state() -> Dictionary:
	var people: Array[String] = []
	for follower: Variant in _people:
		if not is_instance_valid(follower) or not (follower as WgFollower).saved:
			continue
		var path := (follower as Node).scene_file_path
		if path.is_empty():
			log.warn(&"followers", "%s was made in code: it is not saved" % (follower as Node).name)
			continue
		people.append(path)
	var saved := {
		"enabled": enabled,
		"people": people,
		"party": follow_party,
		"count": pokemon_count,
		"chosen_only": follow_chosen,
		"chosen": _place_of(chosen)
	}
	var following := pokemon
	if following != null and not follow_party:
		saved["pokemon"] = {
			"species": str(following.species),
			"form": following.form,
			"shiny": following.shiny,
			"female": following.female
		}
	return saved


## Puts back the line `state()` saw, on the traveller's cell, hidden. The
## party restored first gives `chosen` back by its place.
func restore(saved: Dictionary) -> void:
	reset()
	enabled = bool(saved.get("enabled", true))
	var people: Variant = saved.get("people", [])
	if people is Array:
		for path: Variant in people:
			var packed := (
				load(str(path)) as PackedScene if ResourceLoader.exists(str(path)) else null
			)
			var made := packed.instantiate() if packed != null else null
			if made is WgFollower:
				add(made)
				continue
			if made != null:
				made.free()
			log.error(&"followers", "the saved follower '%s' is not a WgFollower scene" % path)
	pokemon_count = int(saved.get("count", 1))
	follow_chosen = bool(saved.get("chosen_only", false))
	var party: WgPartyService = _party.get_ref() if _party != null else null
	var place := int(saved.get("chosen", -1))
	chosen = party.at(place) if party != null else null
	follow_party = bool(saved.get("party", false))
	var found: Variant = saved.get("pokemon")
	if found is Dictionary and not follow_party:
		var following: Dictionary = found
		follow_pokemon(
			StringName(str(following.get("species", ""))),
			int(following.get("form", 0)),
			bool(following.get("shiny", false)),
			bool(following.get("female", false))
		)


## A new game: no one follows, and following is on.
func reset() -> void:
	for follower: WgFollower in line:
		_leave(follower)
		follower.free()
	_people.clear()
	_pokemon.clear()
	_guests.clear()
	guests = []
	held = false
	enabled = true
	follow_party = false
	pokemon_count = 1
	follow_chosen = false
	chosen = null
	line_changed.emit()


## With `follow_party`: `followed()` in line. Those already following in
## their place keep walking; from the first that differs, the line's
## Pokémon are made again.
func _follow_from_party() -> void:
	var party: WgPartyService = _party.get_ref() if _party != null else null
	if not follow_party or party == null:
		return
	_follow_in(_pokemon, followed())


func _follow_guests() -> void:
	_follow_in(_guests, guests.filter(func(member: WgPokemon) -> bool: return member.is_alive()))


## `wanted` in `row`, those already in their place kept. A line held keeps
## its looks: only those too many leave.
func _follow_in(row: Array[WgFollower], wanted: Array[WgPokemon]) -> void:
	if held:
		_stop_from(row, wanted.size())
		return
	var kept := 0
	while kept < wanted.size() and kept < row.size() and _shows(row[kept], wanted[kept]):
		kept += 1
	_stop_from(row, kept)
	for index in range(kept, wanted.size()):
		var member := wanted[index]
		var female := member.gender == WgPokemon.Gender.FEMALE
		var made := _add_pokemon(row, member.species, member.form, member.is_shiny(), female)
		if made == null:
			return
		made.party_pokemon = member


## True if `follower` shows `member` as it is now.
func _shows(follower: Variant, member: WgPokemon) -> bool:
	if not is_instance_valid(follower):
		return false
	var shown := follower as WgFollower
	return (
		shown.party_pokemon == member
		and shown.species == member.species
		and shown.form == member.form
		and shown.shiny == member.is_shiny()
		and shown.female == (member.gender == WgPokemon.Gender.FEMALE)
	)


## `pokemon`'s place in the watched party, -1 if it is not there.
func _place_of(member: WgPokemon) -> int:
	var party: WgPartyService = _party.get_ref() if _party != null else null
	return party.all().find(member) if party != null and member != null else -1


func _joined(follower: WgFollower) -> void:
	if follower.walkers == null:
		follower.walkers = walkers
	follower.held = held
	follower.tree_exited.connect(_on_follower_exited)
	_put_back(false)
	line_changed.emit()


func _leave(follower: WgFollower) -> void:
	if follower.tree_exited.is_connected(_on_follower_exited):
		follower.tree_exited.disconnect(_on_follower_exited)
	follower.leader = null
	follower.stop()
	if follower.get_parent() != null:
		follower.get_parent().remove_child(follower)


## Each follower follows the one before it, the first the traveller, or
## the last of those it leads (`Wildgrass.walkers.lead()`): someone the
## traveller leads walks ahead of the line.
func _relink() -> void:
	# The traveller freed first as the game quits: no one to follow.
	var ahead: WgWalker = maps.traveller as WgWalker if is_instance_valid(maps.traveller) else null
	var everyone := line
	var seen: Array[WgWalker] = []
	while ahead != null and ahead not in seen:
		seen.append(ahead)
		var led := walkers.led_by(ahead)
		if led == null or (led is WgFollower and led in everyone):
			break
		ahead = led
	for follower: WgFollower in everyone:
		follower.leader = ahead
		ahead = follower


## True if the line shows on the current map: enabled, a walker travelling,
## and the filter hook `followers_shown(shown, map)` agreeing.
func is_shown() -> bool:
	if (
		not enabled
		or maps.current == null
		or not is_instance_valid(maps.traveller)
		or not maps.traveller is WgWalker
		or maps.traveller.get_parent() == null
	):
		return false
	return bool(hooks.filter(&"followers_shown", true, [maps.current]))


## The line back on the traveller's cell, hidden, as when `enabled`
## changes; off the map where it does not show.
func put_back() -> void:
	if is_instance_valid(maps.traveller):
		_put_back()


## Puts the line back beside the traveller, on its cell, hidden; or off the
## map if it does not show there. `all` false: only those off the map.
func _put_back(all := true) -> void:
	_relink()
	if not is_shown():
		_take_out()
		return
	var traveller := maps.traveller as WgWalker
	var at := walkers.tiles.cell_of(traveller.global_position)
	var everyone := line
	everyone.reverse()
	for follower: WgFollower in everyone:
		var placed := follower.is_inside_tree()
		_beside(follower, traveller)
		if all or not placed:
			follower.wait_at(at, traveller.level, traveller.facing)


## Puts `follower` among the traveller's siblings, just before it, so the
## traveller draws over it on the same row. Called from the last follower to
## the first, the first draws over the next.
func _beside(follower: WgFollower, traveller: WgWalker) -> void:
	var parent := traveller.get_parent()
	if follower.get_parent() != parent:
		var at := follower.global_position
		if follower.get_parent() != null:
			follower.get_parent().remove_child(follower)
		parent.add_child(follower)
		follower.global_position = at
	var at_index := traveller.get_index()
	parent.move_child(follower, at_index - 1 if follower.get_index() < at_index else at_index)


func _take_out() -> void:
	for follower: WgFollower in line:
		if follower.get_parent() != null:
			follower.get_parent().remove_child(follower)


## A crossing carries the line on in step; a warp placed it as the
## traveller arrived; a reload keeps its places.
func _on_map_changed(_map: WgMap) -> void:
	if not maps.is_crossing:
		if _arrived:
			_arrived = false
		elif not _keep_places():
			_put_back()
		_places.clear()
		return
	_relink()
	if not is_shown():
		_take_out()
		return
	var traveller := maps.traveller as WgWalker
	var at := walkers.tiles.cell_of(traveller.global_position)
	var all := line
	all.reverse()
	for follower: WgFollower in all:
		var placed := follower.is_inside_tree()
		_beside(follower, traveller)
		if not placed:
			follower.wait_at(at, traveller.level, traveller.facing)


## The screen covered for a warp or a reload: the map left and the line's
## places, kept for its arrival.
func _on_covered() -> void:
	_was_outside = maps.current != null and maps.current.outside
	_places.clear()
	var traveller := maps.traveller as WgWalker if is_instance_valid(maps.traveller) else null
	if traveller == null or not traveller.is_inside_tree():
		return
	for follower: WgFollower in line:
		if follower.is_inside_tree():
			# Where each step under way ends, as the reference's cells.
			_places[follower] = [follower.destination - traveller.destination, follower.facing]


## A warp's arrival, before the screen shows again: the line is placed as
## the filter hook `followers_placed(how, map, why)` says (`why`:
## `arrived`), by default as the reference's: between two maps outside, each
## where it was beside the traveller (`kept`); else one cell behind it, the
## first shown at once (`behind`). `waiting`: hidden on the traveller's cell
## until its first step.
func _on_traveller_arrived(direction: Vector2i, _point: Node2D) -> void:
	var how := &"kept" if _was_outside and maps.current.outside else &"behind"
	how = StringName(hooks.filter(&"followers_placed", how, [maps.current, &"arrived"]))
	_arrived = true
	var placed := false
	if how == &"kept":
		placed = _keep_places()
	elif how == &"behind":
		placed = _place_behind(direction)
	if not placed:
		_put_back()
	_places.clear()


## The line one cell behind the traveller, which arrived facing `direction`:
## the first shown there facing that way, the others hidden under it, each
## showing as the one before it steps off, as the reference stacks them.
## False, placing none, where no step leads from there to the traveller.
func _place_behind(direction: Vector2i) -> bool:
	_relink()
	var everyone := line
	if not is_shown() or everyone.is_empty():
		return false
	var traveller := maps.traveller as WgWalker
	if everyone[0].leader != traveller:
		return false
	var at := walkers.tiles.cell_of(traveller.global_position)
	var behind := at - direction
	if not walkers.tiles.can_step(at, -direction, traveller.level, everyone[0]):
		return false
	everyone.reverse()
	for follower: WgFollower in everyone:
		_beside(follower, traveller)
	everyone.reverse()
	everyone[0].stand_at(behind, at, traveller.level, direction)
	for follower: WgFollower in everyone.slice(1):
		follower.wait_at(behind, traveller.level, direction)
	return true


## Each follower back where `_places` says beside the traveller, facing
## as it did, shown, seen as having just stepped from there onto the cell
## of the one it follows; one that was on that cell waits there, hidden.
## False, placing none, with no places kept.
func _keep_places() -> bool:
	_relink()
	var everyone := line
	if not is_shown() or everyone.is_empty() or _places.is_empty():
		return false
	var traveller := maps.traveller as WgWalker
	var at := walkers.tiles.cell_of(traveller.global_position)
	var ahead := at
	everyone.reverse()
	for follower: WgFollower in everyone:
		_beside(follower, traveller)
	everyone.reverse()
	for follower: WgFollower in everyone:
		var place: Array = _places.get(follower, [Vector2i.ZERO, traveller.facing])
		var cell: Vector2i = at + place[0]
		if cell == ahead:
			follower.wait_at(ahead, traveller.level, place[1])
		else:
			follower.stand_at(cell, ahead, traveller.level, place[1])
		ahead = follower.cell
	return true


## A follower left the tree: if it was freed, the line closes up once it is
## gone.
func _on_follower_exited() -> void:
	_close_up.call_deferred()


func _close_up() -> void:
	var before := _people.size() + _pokemon.size() + _guests.size()
	_people.assign(
		_people.filter(func(follower: Variant) -> bool: return is_instance_valid(follower))
	)
	_pokemon.assign(
		_pokemon.filter(func(follower: Variant) -> bool: return is_instance_valid(follower))
	)
	_guests.assign(
		_guests.filter(func(follower: Variant) -> bool: return is_instance_valid(follower))
	)
	if _people.size() + _pokemon.size() + _guests.size() == before:
		return
	_relink()
	line_changed.emit()


## A map leaving takes no follower with it.
func _on_map_leaving(map: WgMap) -> void:
	for follower: WgFollower in line:
		if map.is_ancestor_of(follower):
			follower.get_parent().remove_child(follower)
