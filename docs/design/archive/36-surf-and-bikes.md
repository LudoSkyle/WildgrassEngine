# Feature 36 — Surfing and the bikes

Status: agreed (Ludovic, 10/12); implemented, but for what it left for later (see [what is left](../36-surf-and-bikes.md)).

The player's ride: on foot, surfing, on the bike, on the Acro Bike. The
engine has none of it today:

- an imported Studio map lets the player **walk on water**: Studio's
  passages never block it, the reference does it by the water's system tags;
- Studio's Surf (common event 9), its landing (10), its bikes (11, 33), its
  Waterfall (26) and Whirlpool (28) run scripts the engine has no words for
  (`gp.set_surfing`, `gp.enter_in_cycling_state`…);
- the bike item is never usable: its condition reads switches 20 and 21
  (the zone allows flying or digging), which nothing holds;
- the player look knows `walk`, `run` and the poses, not a surf or a bike
  sheet.

The Sample uses every piece: a river with a waterfall (map 5), a beach with
rapids and whirlpools (6), a cave with cracked floor, holes and a bike slope
(7), a marsh whose swamp the bike cannot cross (8), the Cycling Road with
its Acro Bike rails and hop spots (10).

## What the reference does

### The water

- Two sets of system tags:
  - **water that starts surfing and blocks walkers**: pond, sea, the four
    rapids;
  - **cells a surfer may stay on**: those, plus bridges, ledges, Acro Bike
    rails, waterfall, under water (a dive spot) and whirlpool.
- The rules apply only to a cell the tile set already lets one walk on, and
  read the ground's tag (a bridge's own tag only for one on the bridge).
- A surfer stepping toward a cell outside the second set **lands**; toward
  a waterfall or a whirlpool, runs common event 26 or 28. Characters named
  `surf_…` are surfers too: they never leave the water.
- The pathfinder and the linked maps' edges apply the same rules.

### Starting to surf

Three ways, all running common event 9 ("Entering surf"):

1. **The action key facing water**, when no event in front started, from
   the ground (not a bridge's deck), the way out and in both open.
2. **Walking into water**, only while switch 4 is on, and only if no
   visible, solid event stands there. Without switch 4, water is a wall.
3. **Surf from the party menu**, shown for any move with a map use. It is
   refused with "It won't have any effect." (22, 108) unless the player
   faces water from the ground, not surfing; else the menu closes and the
   event runs, the Pokémon's index in variable 43.

Common event 9, the Studio project's data:

1. Not surfing, and a party Pokémon knows Surf (eggs and fainted ones
   count): "The water is dyed a deep blue… Would you like to Surf?"
   (37, 12), Yes / No. Nobody knows it: "The water is dyed a deep blue."
   (37, 18).
2. On Yes: the Pokémon chosen in the menu, else the first knowing Surf;
   20 frames; the **field move bar** (below); 40 frames; "{nickname} used
   Surf!" (37, 13).
3. The followers off; the music `PkmRS-Surfing` (a MIDI file); surfing on:
   the shadow hidden, the surf sheet, pace and frequency 4; one plain step
   forward.

**No jump**: the sheet changes on the bank, the player already sitting on
its Pokémon, and steps onto the water. No badge is asked anywhere.

### Landing

Common event 10 ("Exiting surf"), queued by the refused step:

1. one step forward, legs still, **still in the surf sheet**, without the
   bob;
2. the followers back, unless on a bike;
3. the state before surfing: **the bike if the player rode one** (it is
   kept across the water), else walking;
4. the map's music (`autoplay`), 20 frames.

A landing onto a cell the bike cannot cross (tall grass, swamp) takes the
player off the bike.

### The surf sheet and the bob

- The player's sheet `<base>_<m|f>_surf`: 192 × 192, cells of 48 (the walk's
  are 32), the trainer on a generic mount. No Pokémon is drawn apart.
- While surfing the picture bobs by `[1, 1, 0, 0, 0, −1, −1, 0, 0, 0]` game
  pixels, a value every 0.1 s, the phase global (the clock's).
- The walk animation runs while moving, the first drawing at rest.
- The shadow is hidden; a pond ripples under each step (sea: nothing).

### Paces

The reference's speeds, in the engine's cells a second:

| State | Pace | Turn before moving |
|---|---|---|
| walking | 3.75 | 7 frames |
| running | 7.5 | 7 frames |
| surfing | 7.5 | 6 frames |
| bike | 15 | 5 frames |
| Acro Bike | 7.5 | 6 frames |

The run key does nothing while surfing or riding.

### Waterfall and whirlpool

- Common event 26: facing a waterfall, a Pokémon knowing Waterfall: "It's a
  large waterfall… Would you like to use Waterfall?" (37, 14), the bar,
  (37, 15), a sound, then the player climbs while the cell ahead is a
  waterfall (pace 3.75, through), one more step at 7.5 and a closing sound.
  Without the move: (37, 19).
- Common event 28: the same for a whirlpool (texts of file 8999), crossed
  at pace 1.875 above everything.

### Rapids

Rapids push a walker that ends a step on them their way (as ice slides,
but directed), until it is off them. With switch 54 the player turns a
quarter at each cell. No wild Pokémon comes out while sliding.

### The field move bar

A scene over the map, about 2.9 s:

- five band pictures (`transitions/hidden_move_background_01` to `_05`) fade
  in 0.01 s each, then the trainer's `<base>_<m|f>_pokecenter` cell (3, 2)
  at (145, 102) in 0.04 s;
- the strobes (`hidden_move_strobes_01`) shown, scrolling from −320 to 0 in
  a 0.5 s loop;
- the Pokémon's front picture slides from x 416 to 160 (y 168) in 1 s,
  smoothed; its cry; 0.5 s; it slides out to −96 in 1 s;
- everything fades out again, strobes first, the bands last to first.

Studio's Surf, Waterfall, Whirlpool, Strength, Cut, Rock Smash, Headbutt,
Dive and Rock Climb events all show it.

### The bikes

- Studio's items `bike` and `mach_bike` start common event 11, `acro_bike`
  event 33 (feature 32's event items). Usable while not surfing, and while
  riding that bike (to get off) or where the zone allows flying or digging:
  **a bike is allowed where the zone does not forbid warping**. No tile is
  checked: one may get on in tall grass.
- Common event 11, the switches sequential: switch 76 ("can't leave the
  bike") on → "{player} can't use that here." (22, 43); else on the Acro
  Bike → off; on the bike → off (followers back, map music); else on: the
  followers off, the bike state, the sound `se_item_bike`, "{player} got on
  the Bicycle!" (8999, 3), the music `Bike`. Event 33 mirrors it, with no
  sound and the music `09 Bicycle`. The Bike used on the Acro Bike swaps
  bikes in one use.
- Sheets: `_cycle_roll` moving, `_cycle_stop` standing; the Acro Bike's
  wheelie `_cycle_roll_to_wheel` (four drawings, 0.1 s each) then
  `_cycle_wheel`.
- **Cells the bike cannot enter**: tall grass, swamp border, deep swamp.
- **A slope** (Mach Bike tag) slides any walker down it, unless on the bike
  holding Up.
- **Cracked floor**: each step turns the cell into its next tile; once a
  hole, a walker slower than the bike falls (common event 8).
- **The Acro Bike**: B held makes a wheelie; still and held 35 frames, it
  hops in place every 5 frames (12-frame jumps); moving in a wheelie, it
  hops a cell (two over a ledge). Its rails (two tags, one an axis each),
  above the ground, are crossed only on a bike, along their axis, the
  player held on the bike meanwhile. Its hop spots make it hop and hold it.
- **Getting off** is the item again, or by itself: a warp into a zone that
  forbids warping (unless held on the bike), fishing, a black-out. Fly,
  Escape Rope and Teleport keep the bike.
- **Switch 76** holds the player on the bike: the Cycling Road's gates set
  it (map 10, events 4, 9, 14), and its parallel event 11 rolls the player
  down while no key is pressed.
- **Music**: the event plays `Bike`; every warp after plays the sound
  design's `machBike` (or `acroBike`): `09 bicycle` in the Sample. Getting
  off plays the map's.

### Followers, encounters, the save

- The followers **are hidden** while surfing or riding: events 9, 11, 33
  turn the line off and back.
- Wild Pokémon on water come from the cell's tag (pond, sea, under water),
  as on land: nothing is surfing-specific. None comes out during a forced
  move or a slide.
- The Dive Ball's bonus reads "surfing".
- The save keeps the state, the pace, the bike switches and the music.
  A warp keeps surfing only onto water.

### How it loads and builds

The surf and bike sheets are character pictures read through the picture
cache when the state changes; the bar's eight pictures when it opens, a new
scene each time. Nothing is read at each step.

## What we do

### The ride (engine)

A new service, `Wildgrass.ride` (`WgRideService`), and its config `ride`
(`WgRideConfig`). It owns the player's ride and nothing else: the walkers
keep moving, the look keeps drawing, the audio keeps playing; the ride tells
them through their existing hooks.

- **`mode`**: `&""` (on foot), `&"surf"`, `&"bike"`, `&"acro_bike"`; signal
  `changed`. `surfing()`, `riding()` (a bike).
- **Calls**: `surf()` (onto the water ahead: the sheet, one step), `land()`,
  `ride(mode)`, `get_off()`. Each refuses, logged, what cannot be (a bike
  while surfing…). `held` keeps the player on the bike (Studio's switch 76).
- **Story term** `ride:<mode>` (`ride:surf`, `ride:bike`, `ride:` on foot):
  every condition gets it. The battle config's `surfing_condition` becomes
  `ride:surf` in Studio's config (the Dive Ball), `battle/` untouched.
- **Saved**: part `ride` (mode, held). A warp onto a cell that is not water
  ends surfing; onto a map where the bike's condition fails, gets off.

### Water (engine)

- **Tile data `water`** (bool): a walker never steps onto it, unless it
  **swims** (`WgWalker.swims`: the player while surfing, a character made a
  swimmer); a swimmer never steps off it. One rule, in the `can_step`
  filter, for every walker, `walk_to` and wanderers: a pure question.
- **Tile data `water_event`** (String): what a swimmer bumping that cell
  runs instead of going (`waterfall`, `whirlpool`): the ride config's
  `water_events` gives each a common event.
- **The moments** hang on the player's refused step (`bumped`) and its
  interaction, never on `can_step`:
  - **facing water** with nothing to talk to, from level 0: the config's
    `surf_event` (a common event) runs;
  - **walking into water**: the same, while `surf_on_bump` holds (a
    condition; empty: never);
  - **a swimmer bumping land** it may stand on: `land_event` runs, else
    the engine lands (one step in the surf sheet, legs still, no bob, then
    on foot or back on the bike).
- **Surf from the party**: a move's map use is shown as today; a hook
  `map_move_usable` lets the ride refuse Surf unless the player faces water
  from the ground, not surfing: "It won't have any effect." (`wg.party.no_effect`),
  the menu stays open.
- **Rapids**: tile data `current` (a direction): a walker ending a step on
  it slides that way, legs still, until off it, as on ice; `current_turns`
  (a condition, Studio's switch 54) turns the player a quarter each cell.
  A slide brings no wild Pokémon (as today on ice).

### Looks, paces, followers, music (engine)

- **The look**: `WgPlayerLook` gains the states `surf`, `bike`,
  `bike_stop`, `acro_bike`, `acro_bike_stop`, `wheelie_start` and
  `wheelie`; `player_looks` picks the state from the ride and whether the
  player moves. A missing sheet falls back on the walk's.
- **The bob**: the ride config's `surf_bob` (game pixels, one value every
  `bob_seconds`), drawn on the player's picture, not its cell; the shadow
  hidden while surfing.
- **Paces**: the config's `paces` and `hold_seconds` by mode, through the
  `step_pace` hook and the player's input; no running while riding.
- **Followers**: hidden while surfing or riding, through `followers_shown`.
  *Better than the reference*: the line shown is read from the ride, not
  turned off and back by each event. Why: the reference's events disagree
  (event 11 also sets switch 19, 33 does not; a black-out or a rod takes
  the player off the bike and the line never comes back).
- **Music**: the audio config's roles `surf`, `bike`, `acro_bike` play when
  the ride starts and on each map arrival while it lasts (a `map_music`
  filter hook in the audio); getting off plays the map's. A role with no
  sound leaves the map's music playing (see question 1).
- **The field move bar**: a screen `field_move` (`WgFieldMoveScreen`):
  the Pokémon's picture crosses a band with its cry; Studio's look draws
  the reference's. An event command `field_move` shows it for a party
  Pokémon.

### The bikes (engine)

- **Where**: the config's `bike_condition` (empty: anywhere). Tile data
  `no_bike`: the bike never enters it.
- **The item**: the bikes are event items (feature 32), as Studio's are; a
  plain game writes its common event with the command `ride` (on, off,
  swap) — one way, events, for surfing and the bikes alike (see the
  technical question).
- **Slope**: tile data `slope` (the way down): a walker slides down it,
  unless on the bike pressing the other way.
- **Cracked floor**: tile data `cracks_to` (the tile it becomes once
  stepped off) and `hole` (a walker slower than `hole_pace` falls: the
  config's `hole_event`).
- **The Acro Bike**: the wheelie, the hops, the rails (tile data `rail`, an
  axis, above the ground) and the hop spots (`hop`), as the reference's.
  Its B is the movement's `run` action. The ride config's
  `wheelie_seconds` (0.4, the player held still while it rears up or
  comes down), `hop_wait` (35 frames), `hop_every` (5 frames) and
  `hop_seconds` (12, 14, 16 frames by the cells hopped). Hops in place run
  in the ride's frame; a hop a way pressed goes through a filter hook
  `step_taken` the player's input asks before each step, so walking does
  not know the ride. A hop lands through `WgWalker.jump_by`, onto a solid
  hop spot too. The hold on a hop spot (and on a rail) is derived, not
  saved: `holding()` is `held` or the spot, and the `held_flag` says it.
  The look's states `wheelie_start` (its four drawings played) and
  `wheelie`. The rails (`rails.gd`): the ride's own `can_step` rule, above
  the ground only, lets the player on either bike onto a rail along it and
  off it onto a rail or a ramp; the Acro Bike hops onto one any way, as
  the reference's sideways hops between rails. A filter hook
  `walker_facing` keeps the player on a rail facing along it, or toward a
  ramp beside it.

### The Studio layer

- **Import**: pond, sea, rapids, under water, waterfall and whirlpool become
  `water`; waterfall and whirlpool also `water_event`; the rapids
  `current`; tall grass and both swamps `no_bike`; the Mach Bike tag
  `slope` (up); cracked floor `cracks_to`, holes `hole`; the Acro Bike tags
  `rail` and `hop`. The tile set of an older import gets the new layers
  (as SMP-011).
- **Config**: `surf_event` 9, `land_event` 10, `water_events` {waterfall:
  26, whirlpool: 28}, `surf_on_bump` `switch_4`, `current_turns`
  `switch_54`, `bike_condition` `switch_23|switch_17|switch_20|switch_21`,
  `hole_event` 8; the sound design's `surf`, `machBike`, `acroBike` as the
  roles `surf`, `bike`, `acro_bike`.
- **Held switches**: 23 and 17 read and set the ride (bike, Acro Bike),
  76 its `held`; 20 and 21 read the current zone (flying allowed, digging
  allowed), from the zone records the import already reads.
- **Words for the scripts**: `gp.surfing?`, `gp.cycling?`, `gp.set_surfing`,
  `gp.enter_in_surfing_state`, `gp.leave_surfing_state`,
  `gp.enter_in_cycling_state`, `gp.enter_in_acro_bike_state`,
  `gp.leave_cycling_state`, `gp.move_forward`, `party.has_skill?`,
  `pokemon_index`, `pfm_text.set_pknick`, `hm_bar_animation_on_map`,
  `gm.autoplay`; in `studio_character.gd` and helpers (the script context
  is at its size limit).
- **Sheets**: `set_appearance_set` maps `<base>_<g>_surf`, `_cycle_roll`,
  `_cycle_stop`, `_cycle_wheel`, `_cycle_roll_to_wheel` to the new states.
- **The bar's look**: `StudioFieldMoveScreen`, the reference's pictures,
  places and times above.

### How we load and build

- The sheets are read once, when the look is set, as the walk's are.
- The bar's screen is prepared as the game starts (`screens.prepare_all()`),
  its pictures read once and kept; an opening fills the Pokémon's picture.
- A step reads the cell's tile data, as it does for ice: no allocation.

## Settings

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| `ride.surf_event` | 0 (none: water is a wall) | 9 | its own event |
| `ride.land_event` | 0 (the engine lands) | 10 | 0 |
| `ride.water_events` | {} | {waterfall: 26, whirlpool: 28} | — |
| `ride.surf_on_bump` | "" (never) | `switch_4` | "" |
| `ride.current_turns` | "" | `switch_54` | — |
| `ride.bike_condition` | "" (anywhere) | 23, 17, 20 or 21 on | its zones |
| `ride.hole_event` | 0 | 8 | — |
| `ride.hole_pace` | 15 | 15 | — |
| `ride.paces` | surf 7.5, bike 15, acro 7.5 | the same | the same |
| `ride.hold_seconds` | surf 0.1, bike 0.083, acro 0.1 | the same | the same |
| `ride.surf_bob` | [1,1,0,0,0,−1,−1,0,0,0] every 0.1 s | the same | its own |
| audio roles `surf`, `bike`, `acro_bike` | silent | the sound design's | its tracks |

## Pull requests, in order

| # | Piece |
|---|---|
| 1 | The ride and the water: service, `water`, swimmers, the moments, `ride` command, `ride:` term, save, warps |
| 2 | Looks, bob, paces, followers, music |
| 3 | The field move bar: screen, command |
| 4 | Studio surfing: import, config, held switches, words, sheets, the bar's look, waterfall and whirlpool |
| 5 | Rapids (engine and Studio) |
| 6 | The bikes: condition, `no_bike`, slope, cracked floor and holes, held, warps (engine and Studio) |
| 7 | The Acro Bike: wheelie, hops, rails, hop spots (engine and Studio) |

Not in this feature (each later, its own): the swamp's sinking sheets,
puddles splashing, fishing sheets (`_fish`, `_surf_fish`), diving (Studio's
event 29 is an empty placeholder).

## Decisions

- **One way to start a ride**: the engine gives the state, the moments and
  the commands; a game writes its common events (Studio's are 9, 10, 11,
  33), the wiki shows one. No flow built in beside them. Chosen
  10/12/2026.
- **Music while surfing**: a game's `surf` role plays; with none Godot
  plays (the Sample's is a MIDI file), the map's music goes on. Chosen by
  Ludovic, 10/12/2026.
- **After a warp**, the ride's music stays, surfing as on a bike. *Better
  than the reference*: it keeps the bike's music but forgets surfing's.
  Chosen by Ludovic, 10/12/2026.
- **Onto the water**: no jump, as the reference: the surf sheet on the
  bank, then a step; off it, a step in the surf sheet without the bob.
  Chosen by Ludovic, 10/12/2026.
