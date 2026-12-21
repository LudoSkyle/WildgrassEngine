## The Nuzlocke mode (feature 33), on while the `nuzlocke` config's flag is:
## a Pokémon knocked out at a battle's end leaves the party for the
## graveyard, its held item back in the bag; the first wild battle in a zone
## locks it, no ball caught there any more; a fainted Pokémon is not revived
## in a battle; a battle that may be lost is a blackout all the same. Its
## zone is the last one entered that shows its banner, as the reference's.
class_name WgNuzlockeService
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")

var log: _Log
var story: WgStoryService
var party: WgPartyService
var bag: WgBagService
var pokedex: WgPokedexService
var maker: WgPokemonService
## The Pokémon the mode took from the party, the first buried first, each
## battle's in the party's order; saved.
var graveyard: Array[WgPokemon] = []

var _config: _ConfigRegistry
var _zones: WgZonesService
## The zones locked, no ball caught there any more.
var _locked: Array[StringName] = []
## The last zone entered that shows its banner; "" before any.
var _zone: StringName = &""


func _init(logger: _Log, config_registry: _ConfigRegistry) -> void:
	log = logger
	_config = config_registry


func config() -> WgNuzlockeConfig:
	return _config.get_config(&"nuzlocke") as WgNuzlockeConfig


## Follows the zones `maps` enters, `zones` saying which show a banner.
func follow(maps: WgMapsService, zones: WgZonesService) -> void:
	_zones = zones
	maps.zone_changed.connect(_on_zone_changed)


## True while the mode is on.
func is_on() -> bool:
	return _flag(config().on_flag)


## True if no ball catches in the zone the player is in.
func catch_locked() -> bool:
	return is_on() and _zone in _locked


## The mode's rules on `setup`, before its battle is played: no reviving,
## its zone's lock, a defeat a blackout unless the config's flag allows it.
func prepare(setup: WgBattleSetup) -> void:
	if not is_on():
		return
	setup.nuzlocke = true
	setup.catch_locked = catch_locked()
	if not _flag(config().defeat_allowed_flag):
		setup.can_lose = false


## After `battle`, the mode on: the party's knocked out buried, then each
## Pokémon fought beside the player's or against it, caught or not, may lock
## the zone.
func after(battle: WgBattle) -> void:
	if not is_on():
		return
	bury()
	for side: Array in battle.sides:
		for battler: WgBattler in side:
			if not _BattleTrainer.is_player_s(battler):
				_lock(battle, battler.pokemon.species)


## The mode on, each knocked out Pokémon of the party leaves it for the
## graveyard, its held item back in the bag: after those buried before, in
## the party's order, as the reference's. After a battle, or poison on the
## map (`Wildgrass.field_steps`).
func bury() -> void:
	if party == null or not is_on():
		return
	var at := graveyard.size()
	for index in range(party.size() - 1, -1, -1):
		var pokemon := party.at(index)
		if pokemon.is_egg() or pokemon.hp > 0:
			continue
		if not pokemon.held_item.is_empty() and bag != null:
			bag.add(pokemon.held_item)
		pokemon.held_item = &""
		graveyard.insert(at, party.remove(index))


## Locks the zone after a wild battle, unless locked already; with the
## duplicates clause, not for `species` caught before and nothing caught.
func _lock(battle: WgBattle, species: StringName) -> void:
	if _zone in _locked or battle.setup.kind == &"trainer":
		return
	var caught_before := pokedex != null and pokedex.is_caught(species)
	if config().duplicates_free and caught_before and battle.caught == null:
		return
	_locked.append(_zone)


func _on_zone_changed(_old: StringName, new_zone: StringName) -> void:
	var zone: WgZone = _zones.find(new_zone) if _zones != null and _zones.has(new_zone) else null
	if zone != null and zone.shows_banner:
		_zone = new_zone


func _flag(flag_name: String) -> bool:
	return not flag_name.is_empty() and story != null and story.has(StringName(flag_name))


## The `nuzlocke` part of a saved game: the zones locked, the zone the
## player is in, the graveyard.
func state() -> Dictionary:
	return {
		"locked": _locked.map(func(zone: StringName) -> String: return str(zone)),
		"zone": str(_zone),
		"graveyard":
		graveyard.map(func(pokemon: WgPokemon) -> Dictionary: return pokemon.to_data()),
	}


func restore(saved: Dictionary) -> void:
	reset()
	var locked: Variant = saved.get("locked", [])
	for zone: Variant in locked if locked is Array else []:
		_locked.append(StringName(str(zone)))
	_zone = StringName(str(saved.get("zone", "")))
	var buried: Variant = saved.get("graveyard", [])
	for data: Variant in buried if buried is Array else []:
		if not data is Dictionary:
			continue
		var pokemon := WgPokemon.from_data(data)
		if maker != null and not maker.bind(pokemon):
			log.warn(
				&"nuzlocke", "a buried Pokémon's species '%s' is not in the game" % pokemon.species
			)
		graveyard.append(pokemon)


## A new game: nothing locked, nobody buried.
func reset() -> void:
	_locked.clear()
	_zone = &""
	graveyard.clear()
