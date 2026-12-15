This page covers roaming Pokémon: one Pokémon that moves from map to map, comes out instead of a wild Pokémon where it is, runs away from battle, and keeps its HP and status until it is caught or fainted.

> **Example:** once the player meets Latias in the park, it roams Routes 5 and 20. Stepping into their grass may bring it out; it runs away, wounded, and waits on the other route. Caught, it roams no more.

## Principle

- A roaming Pokémon (`WgRoamer`) is one `WgPokemon`, kept as it is: the HP, status and PP a battle leaves it are there at the next.
- It roams over a list of maps, and is on one of them at a time (`map`). It comes out of the tiles of its `terrain` and `area` there (see [Add wild Pokémon](Add-wild-Pokemon)).
- On a step that brings a wild Pokémon out, a roaming Pokémon alive on the player's map, terrain and area comes out instead, one chance in its `chance`. A Repel does not keep it away. Elsewhere, the tables' Pokémon come out as usual.
- Its battle is against the Pokémon itself, which runs away as soon as nothing holds it in (`foe_flees`, see [Start a wild battle](Start-a-wild-battle)). The battle spots it.
- Where it goes: added, it is placed on one of its maps. Then, each time the player arrives on a map (a warp, a door, a crossing) and after each battle against a roaming Pokémon, one **spotted** on the player's map goes to another of its maps, drawn, and is no longer spotted. One not spotted stays where it is. One roaming a single map stays on it.
- Caught or fainted, it roams no more.
- The roaming Pokémon are saved with the game (the `encounters` save part). A loaded game's map moves none.

## Where things go

| What | Where | Format |
|---|---|---|
| The roaming Pokémon | `Wildgrass.encounters.roaming`, from your event scripts or code | `WgRoaming` |
| Where one goes | the filter hook `roamer_move` | Callable |
| Its tiles | the map's TileSet, custom data layers `encounter` and `encounter_area` | `String`, `int` |

## Steps

1. Give the maps it roams a step table on its terrain (`grass` here): a roaming Pokémon comes out only on a step that brings a wild one out (see [Add wild Pokémon](Add-wild-Pokemon)).
2. In the event that sets it free, a script command (`WgEventScript`, see [Write an event script](Write-an-event-script)) makes the Pokémon and makes it roam:

```gdscript
var latias := Wildgrass.pokemon.make(&"latias", 40)
Wildgrass.encounters.roaming.add(latias, [&"route_5", &"route_20"])
```

3. To know later whether it was caught, read the Pokédex (`Wildgrass.pokedex`), or keep its battles' results with the signal `fought`:

```gdscript
func _ready() -> void:
	Wildgrass.encounters.roaming.fought.connect(_on_roamer_fought)


func _on_roamer_fought(roamer: WgRoamer, result: StringName) -> void:
	if result == &"caught":
		Wildgrass.story.set_flag(&"latias_caught")
```

## Roam otherwise

The filter hook `roamer_move` receives the map the roaming Pokémon is on (empty before it is placed), then the `WgRoamer` and the id of the map on screen, and returns the map it goes to. The engine's handler, `wildgrass_roaming`, is the rule above (`WgRoaming.move_as_the_reference`); add yours under that name to replace it. Here, it goes to any of its maps at each arrival:

```gdscript
func _ready() -> void:
	Wildgrass.hooks.add(WgRoaming.MOVE_HOOK, &"wildgrass_roaming", _wander)


func _wander(_map: StringName, roamer: WgRoamer, _here: StringName) -> StringName:
	return roamer.maps.pick_random()
```

A new map makes it unspotted. A handler may also change its `terrain` or `area`. See [Hook into the engine](Hook-into-the-engine).

## The roaming Pokémon in code

`Wildgrass.encounters.roaming` is a `WgRoaming`:

| Call | Does |
|---|---|
| `add(pokemon, maps, terrain, area, chance)` | makes `pokemon` roam over `maps` (`terrain` `grass`, `area` 0, `chance` 1 by default), placed at once; one already roaming (its code) roams so instead, never twice; its `WgRoamer`, or null without maps |
| `remove(pokemon)` | stops it roaming; false if it did not |
| `find(pokemon)` | its `WgRoamer` (by its code), or null if it does not roam |
| `all()` | every roaming Pokémon |
| `spot(roamer)` | marks every one spotted: a world map showed where they are; given one, only it ([Name places](Name-places)) |
| `appearing(terrain, area)` | the one coming out on the map on screen, its chance drawn, or null; `Wildgrass.encounters.roll()` asks it |
| `arrived()`, `ended(roamer, result)`, `drop_fainted()`, `move(roamer)` | what the engine calls on arriving on a map and after a battle |
| `MOVE_HOOK`, `move_as_the_reference(map, roamer, here)` | the hook's name, the engine's handler |
| `state()`, `restore(saved)` | as the save keeps them |

The signal `fought(roamer, result)` is sent after each battle against one (`caught`, `won`, `fled`, `foe_fled`…); a caught or fainted one is already gone.

A `WgRoamer` has `pokemon`, `chance`, `maps`, `terrain`, `area`, `map` (where it is) and `spotted`; `is_at(map, terrain, area)` says whether it may come out there. `Wildgrass.encounters.roamer_of(roamer, terrain)` is the wild Pokémon it comes out as: `pokemon`, `foe_flees` and `roamer` beside the usual keys, which the hook `wild_encounter` sees too.

## In a Studio project

Studio's scripts use the reference's words, on `wild_battle`: `add_roaming_pokemon(chance, proc_id, pokemon)` makes a Pokémon (or Studio's hash) roam by the route `proc_id`. The reference's two routes are there: 0, map 1's grass of terrain tag 1; 1, maps 5 and 20's grass of terrain tag 0. Each route gives Studio's map numbers, its zone type and its terrain tag (the area). A game adds its own to the `routes` of `studio_wild_battle.gd`, once, before its scripts run:

```gdscript
const StudioWildBattle := preload("res://addons/wildgrass/studio/studio_wild_battle.gd")

StudioWildBattle.routes[2] = {"maps": [7, 8], "zone_type": 2, "tag": 0}
```

`remove_roaming_pokemon`, `roaming`, `roaming_pokemons`, `each_roaming_pokemon` and `on_map_viewed` do as the reference's. A Pokémon kept in `user_data` reads as the roaming one of its code while it roams. After a battle against it, it is kept as the battle left it, so a fainted one still reads fainted: wherever Studio's scripts run, the game's script context being Studio's or made from it.

## See also

- [Add wild Pokémon](Add-wild-Pokemon): the tiles, the tables, the steps.
- [Start a wild battle](Start-a-wild-battle): the battle, a foe running away.
- [Hook into the engine](Hook-into-the-engine): the hooks.
