This page covers the player's ride: water on the map, surfing onto it and back to land, the bikes, the `ride` config, the `WgEventRide` command and `Wildgrass.ride` in code.

> **Example:** the player faces a lake and presses the action key. Your common event 9 asks "Would you like to Surf?"; on Yes the player steps onto the water and crosses it. Walking into the far bank, your common event 10 runs and the player steps ashore, back on the bike it rode before.

## Principle

`Wildgrass.ride` (a `WgRideService`) holds the player's ride: on foot, `surf`, `bike` or `acro_bike`. It gives the state, the moments and the commands; your common events say and show the rest. Nothing starts by itself: until the config names an event, water is a wall.

- **Water** is a cell whose tile data `water` is on. A walker never steps onto it, unless it **swims** (`WgWalker.swims`: the player while surfing, or a character you make a swimmer). A swimmer never steps off it, but to jump a ledge in the water or onto the land it was let onto. The rule is the ground's: a walker on a bridge's deck walks over the water below. It holds for every walker, routes and path searches too.
- **The moments**, for the player walking by its own input (not held, not walked by a script):
  - the action key facing water, nothing else answering, from the ground: the config's `surf_event` runs;
  - walking into water, while the `surf_on_bump` condition holds: the same, with no bump sound;
  - surfing, walking into land it could stand on: the way onto that cell opens, for the player only, until its next step ends; then `land_event` runs, or with none the engine steps it ashore;
  - surfing, walking into a cell whose tile data `water_event` names an entry of `water_events` (a waterfall): that common event runs.
- **Surfing** keeps the bike ridden before it: landing, the player is back on it. A warp onto land ends surfing; a step through walls onto land does not (a ramp taking the surfer over land, back into the water).
- **Surf in the party**: a move whose map use is the `surf_event` is refused with "It won't have any effect." unless the player could start surfing; the screen stays open.
- The ride is saved with the game (part `ride`) and read in conditions as `ride:surf`, `ride:bike`, `ride:acro_bike`, or `ride:` on foot ([Set story flags](Set-story-flags)).

## Where things go

| What | Where | Format |
|---|---|---|
| The events that start and end surfing | `res://config/ride.json` or `.tres` | `WgRideConfig` |
| Water, a waterfall | your TileSet's custom data | `water` (bool), `water_event` (String) ([Set up tiles](Set-up-tiles)) |
| What is said and shown | your common events | `WgCommonEvent` ([Add a common event](Add-a-common-event)) |

## Steps

1. **Mark the water.** In your TileSet, add the custom data layers `water` (bool) and, for a waterfall, `water_event` (String). Tick `water` on the sea and pond tiles; give the waterfall `water_event` `waterfall`. Leave them walkable: no polygon.
2. **Name the events** in `res://config/ride.json`:

   ```json
   {
   	"surf_event": 9,
   	"land_event": 10,
   	"water_events": {"waterfall": 26},
   	"surf_on_bump": ""
   }
   ```

3. **Write common event 9**, "Entering surf": a `WgEventChoices` "Would you like to Surf?" Yes / No; under Yes, a `WgEventFieldMove` with `index_value` `party_chosen` (the bar, below), a `WgEventSay` "Lapras used Surf!" then a `WgEventRide` with `mode` `surf`. The player sits on its mount on the bank and steps onto the water.
4. **Write common event 10**, "Exiting surf": a `WgEventRide` with `mode` `land`. Leave `land_event` at 0 and the engine lands the player by itself.
5. **Give the player Surf**: a move with `map_use` 9 shows in the party screen and runs event 9 once the menu is shut ([Show the party and summary](Show-the-party-and-summary)).

## The `ride` config

| Setting | Default | |
|---|---|---|
| `surf_event` | 0 | the common event run when the player may start surfing; 0: none, water is a wall |
| `land_event` | 0 | the common event run when the surfing player walks into land; 0: the engine lands it |
| `water_events` | `{}` | each `water_event` tile data → the common event a swimmer walking into it runs |
| `surf_on_bump` | empty | a condition: while it holds, walking into water runs `surf_event`; empty: never |
| `current_turns` | empty | a condition: while it holds, the player pushed by rapids turns a quarter left at each cell; empty: never |
| `bike_flags` | none | each bike (`bike`, `acro_bike`) → a story flag on while the player rides it; a script setting it gets the player on or off it |
| `held_flag` | empty | a story flag that is `held`; it also says `holding()` (on while the player stands on a hop spot or a rail) |
| `bike_condition` | empty | a condition: where a bike may be ridden; a warp where it fails gets the player off, unless held; empty: anywhere |
| `hole_event` | 0 | the common event run when the player falls through a hole; 0: none falls |
| `hole_warps` | `{}` | each map with holes (its id, or its number in the `map` config's `numbers`) and where they lead, `[map below, x offset, y offset]`: `{"7": [7, 0, 35]}` drops the player 35 cells down map 7 |
| `hole_pace` | 15.0 | a player slower than this, in cells a second, falls through the hole a cracked floor becomes |
| `paces` | `{"surf": 7.5, "bike": 15.0, "acro_bike": 7.5}` | each ride's pace, in cells a second; a ride left out walks |
| `hold_seconds` | `{"surf": 0.1, "bike": 0.083, "acro_bike": 0.1}` | each ride's hold before a step: a shorter tap only turns; left out: the movement's |
| `surf_bob` | `[1, 1, 0, 0, 0, -1, -1, 0, 0, 0]` | the surfing player's picture moves by these game pixels, one every `bob_seconds`; empty: still |
| `bob_seconds` | 0.1 | how long each `surf_bob` value lasts |
| `wheelie_seconds` | 0.4 | the Acro Bike: how long the player takes to rear up onto its back wheel, or come down, held still meanwhile |
| `hop_wait` | 0.583 | held still in a wheelie this long, it hops in place |
| `hop_every` | 0.083 | hopping, or on a hop spot, it waits this long on the ground between hops |
| `hop_seconds` | `[0.2, 0.233, 0.267]` | how long a hop lasts in the air: in place, one cell, two over a ledge |

## How it looks and sounds

- **Pace**: riding, the player goes at its ride's pace and never runs.
- **The sheets**: a `WgPlayerLook` gives the sheet of each ride, `surf`, `bike`, `acro_bike`, and of a bike standing, `bike_stop`, `acro_bike_stop` ([Change the player's look](Change-the-player-look)). A missing `_stop` sheet shows the ride's; a missing ride's, the walk's.
- **Surfing**, the player bobs on the water (`surf_bob`) and casts no shadow.
- **Followers** hide while the player rides and come back on foot ([Add a follower](Add-a-follower)).
- **The music**: the `audio` config's `surf`, `bike` and `acro_bike` sounds play instead of each map's music while the player rides, warps included. A ride with no sound the engine can play changes nothing: the map's music, or the one an event played, goes on ([Play music and sounds](Play-music-and-sounds)).

## Rapids

Give a water tile the custom data `current` (Vector2i), the way it pushes. A walker ending a step on it slides that way, legs still, facing it, as on ice, until it is off every current; one pushed into what stops it stays there. A slide brings no wild Pokémon. While the `ride` config's `current_turns` holds, the player turns a quarter left at each cell instead; the `slide_facing` filter hook lets your game choose ([Hook into the engine](Hook-into-the-engine)).

## Bikes: where they go, slopes, cracked floors

- **No bike**: give tall grass and swamps the custom data `no_bike` (bool). The player on a bike never steps on them; landing on one from the water, it leaves the bike it surfed from.
- **No prints**: on a bike, the player leaves no prints in sand, its tiles marked `no_bike_particle` ([Show an emotion](Show-an-emotion)); off it, it leaves them again. Its `prints` stays as it was.
- **Where a bike goes**: the `ride` config's `bike_condition`. A warp where it fails gets the player off its bike, unless `held`; blacking out always does; `can_ride()` says whether one may be ridden here, for your bike item's condition.
- **Slopes**: give a tile the custom data `slope` (Vector2i), its way down. A walker ending a step on it, or standing on it, slides down it until off it, facing down. The player on the bike (not the Acro Bike) pressing the way up climbs it and stands on it; the `slope_holds` filter hook lets your game hold others ([Hook into the engine](Hook-into-the-engine)).
- **Cracked floors**: give a cracked floor's tile the custom data `cracks_to` (Vector2i), the offset in its atlas of the tile it becomes, and that tile the custom data `hole` (bool). Every tile of the cell with `cracks_to` turns, so a hidden tag layer and the picture under it can both turn. The player walking onto the floor turns it at once; at the step's end it falls, running `hole_event`, if it was slower than `hole_pace`. Walking onto a hole, or standing on one with no way pressed, it falls whatever its pace. Your hole event calls `hole_warp()` to take it below, then `tread()` where it lands: a cracked floor there turns, and it falls again through a hole. The floor comes back when the map is shown again.

## The Acro Bike: wheelie, hops, hop spots

On the Acro Bike, as in the reference, the `run` action ([Make the player walk](Make-the-player-walk)) does tricks:

- **Wheelie**: held, the player rears up onto its back wheel in `wheelie_seconds`, held still meanwhile; riding, it does so at the next cell. It stays up while the action is held, moving or not. Released, it comes down the same way, standing or at the next cell, unless it is hopping or in the air.
- **Hops**: held still in a wheelie for `hop_wait`, the player hops in place. While the action stays held it hops again each `hop_every` on the ground. Once it hops, a way pressed hops a cell that way: where a step could go, onto a hop spot, or two cells over a ledge. Onto ice, a current or a slope, or where it cannot hop, it steps. It hops no more once it stands still with the action released.
- **Hop spots**: give a tile the custom data `hop` (bool). On the Acro Bike, a hop lands on it even if it is solid. Standing on it, the player hops in place by itself each `hop_every` and is held on the bike (`holding()`, the `held_flag` on) until it hops off.
- A hop is no step: no wild Pokémon comes out, and a hop in place sets off nothing under the player. A hop onto a cracked floor turns it, and the player, slower than `hole_pace`, falls through it.
- **Rails**: give a rail's tile the custom data `rail` (Vector2i), its axis: `(0, 1)` up and down, `(1, 0)` left and right, with `floor` 1 (a deck) and solid ground under it; reach it from a ramp. Above the ground, only the player on either bike steps onto a rail, along it; hopping on the Acro Bike, it hops onto one any way. From a rail it goes on only onto a rail or a ramp. On a rail the player is held on its bike (`holding()`) and faces along it, or toward a ramp beside it; nothing to save, the hold comes from where it stands.
- **The sheets**: `wheelie`, and `wheelie_start`, whose four drawings play over `wheelie_seconds` as the player rears up, and backwards as it comes down. A missing `wheelie_start` sheet shows the `wheelie` one, still; a missing `wheelie` sheet, the `acro_bike` one.

## The field move bar

The screen `field_move` (`WgFieldMoveScreen`) shows a Pokémon using a move on the map: a band fades in, the Pokémon's front picture slides in from the right, cries as it stops, waits, slides out to the left, and the band fades out; about 2.7 s, every key held meanwhile. Show it with the `WgEventFieldMove` command, or in code:

```gdscript
Wildgrass.screens.open(&"field_move", {"pokemon": Wildgrass.party.at(0)})
```

Its steps are its exported times, `fade_in` (0.1), `slide_in` (1), `hold` (0.5), `slide_out` (1), `fade_out` (0.1); its nodes `Band` and `Picture`. To draw your own, point `wildgrass/screens/field_move` to your scene ([Replace a screen](Replace-a-screen)); Studio's is `studio_field_move_screen.tscn` ([Studio: Draw screens as Studio](Studio-Draw-screens-as-Studio)).

## A Studio project

The import names Studio's events in the `ride` config (9 and 10, 26 and 28 for the waterfall and whirlpool) and marks its water tiles ([Studio: Import a project](Studio-Import-a-project)). Its common events call Studio's words, written by hand in GDScript: `gp.enter_in_surfing_state()`, `pokemon_index(&"has_skill", &"surf")`, `text.set_pknick(…)`, `await hm_bar_animation_on_map(…)`, `gm.autoplay()` ([Studio: Write scripts by hand](Studio-Write-scripts-by-hand)). A look set by `set_appearance_set` takes the `_surf`, `_cycle_roll` and `_cycle_stop` sheets, and `_cycle_roll_to_wheel` and `_cycle_wheel` for the wheelie. The bike tags get the engine's data: tall grass and the swamps `no_bike`, the Mach Bike tag a `slope` down, the cracked floor `cracks_to` the hole, the hole `hole`, falling through it runs common event 8; the Acro Bike's rails (411 up and down, 412 left and right) a `rail` on a deck, its hop spot (414) `hop`. The bike's words are `gp.cycling()`, `gp.enter_in_cycling_state()`, `gp.leave_cycling_state()`; switches 23, 17 and 76 read and set the ride (on the bike, on the Acro Bike, held on it).

## The `WgEventRide` command

| `mode` | Does |
|---|---|
| `surf` | onto the water ahead (on water already: surfs where it stands) |
| `land` | onto the land ahead, back on foot or its bike once there; on land already: at once |
| `bike`, `acro_bike` | on that bike |
| empty | off the bike |

What cannot be is logged on the `ride` channel and the list goes on.

## In code

| Call | Does |
|---|---|
| `mode`, `surfing()`, `riding()` | the ride: `&""`, `&"surf"`, `&"bike"`, `&"acro_bike"`; surfing; on a bike |
| `can_surf()` | the player could start surfing now: on the ground, facing water it could step onto |
| `surf()`, `land()` | starts or ends surfing, as the command; false if refused |
| `ride(bike)`, `get_off()` | on a bike, off it; refused while surfing; `get_off()` refused while `holding()` |
| `take_off()` | ready for a flight (Fly does it): surfing ends at once, back on the bike ridden before it or on foot; `held` let go; the player on level 0; a bike ridden stays |
| `can_ride()` | a bike may be ridden here: not surfing, `bike_condition` holds |
| `held` | keeps the player on its bike |
| `holding()` | the player is kept on its bike: `held`, standing on a hop spot on the Acro Bike, or on a rail |
| `wheelie` | the Acro Bike's wheelie: `&""`, `&"rising"`, `&"up"`, `&"lowering"` |
| `await hole_warp()` | the player down the holes of the map shown, as `hole_warps` says, with no transition (freeze the screen before); false if the map has none |
| `tread()` | the player treads the cell it stands on: a cracked floor turns, a hole lets it fall (`hole_event`) |
| `changed(mode)` | signal: the ride changed |

```gdscript
if Wildgrass.ride.can_surf():
	Wildgrass.ride.surf()
Wildgrass.ride.changed.connect(func(mode: StringName) -> void: print("now ", mode))
```

The `bump` filter hook lets your game take the player's refused step before it bumps, and `map_move_usable` refuse a move from the party ([Hook into the engine](Hook-into-the-engine)).

## Check it

Walk into the water: the player bumps. Face it and press the action key: event 9 runs. A refusal logs on the `ride` channel, as "surf: no water the player can reach ahead" ([Read the log](Read-the-log)).

## See also

- [Set up tiles](Set-up-tiles)
- [Add a common event](Add-a-common-event)
- [Make the player walk](Make-the-player-walk)
- [Hook into the engine](Hook-into-the-engine)
