# Feature 0 bis — Services that know each other's types

Status: agreed (Ludovic, 05/12: the six proposals as written); steps 1 to 5 implemented.

The engine is a set of services (`Wildgrass.party`, `.story`, `.bag`…),
each one replaceable (feature 0). They work together: the battles read the
party, the events give items, the screens say texts. Today most of these
links have **no type**. This change gives them their type, builds and links
the services **in one place**, and keeps it so. Nothing the player sees
changes.

## What we have

Measured on `develop` (098386b):

| | Count |
|---|---|
| Services built by the autoload | 47 |
| Service scripts with a `class_name` | 0 (of the 52 scripts the autoload preloads) |
| Fields typed `Object` | 112, in 37 files: about 108 hold a service, 2 the engine itself, 2 something else |
| Calls to a service by name, `x.call(&"all")` | about 355 (of 385 `call(&"…")`) |
| Services reached by name, `x.get(&"maps")` | 116 |
| Screens with their own copy of `_service()` (a service from the open's arguments, else from `/root/Wildgrass` by name) | 17 |
| Lines linking services by hand in `wildgrass.gd` (`battles.party = party`) | 51 |
| The same links, again, in the tests' world (`walking_world.gd`) | 41 |

A service given at construction is typed (`var _maker: _PokemonMaker`).
A service set afterwards is `Object`, and is used by name:

```gdscript
var party: Object          # battles.gd
...
for pokemon: WgPokemon in party.call(&"all"):
```

What it costs:
- **No check before the game runs.** A method renamed, removed, or a wrong
  argument is found by a test, or in the game, never by Godot's parser.
- **No help in the editor.** No completion, no "go to definition", no
  "find uses" across services.
- **Each new service is linked twice**, in the autoload and in the tests'
  world, by hand, in the right order. The two lists drift.
- **The screens find their services by name**, through 17 copies of the same
  helper.

The fields are `Object` since the start (feature 21, 24/11): the code says
why they are set late ("set once the bag exists"), nothing says why they
have no type. A test settles the usual fear, a loop of scripts that
reference each other:

- **Spike, preload constants** (`/tmp`, thrown away): the 18 `Object`
  fields of `events.gd` typed with `preload` constants, and `event_run.gd`'s
  link back to the events (a loop: each script names the other). 1 552
  tests green, exit 0, no leak.
- **Spike, `class_name`**: the same 19 fields typed with a `class_name` on
  each of the 19 services (`WgEventsService`…). 1 552 tests, one failing:
  the test that lists the engine's public classes exactly
  (`wildgrass_test`), which now finds 19 more. Nothing else.

Godot 4.7 resolves both kinds of loop. The only real question is the API:
a `class_name` makes a service a public class of the engine.

## What we do

### 1. Every link has its service's type

- Each service script gets a `class_name` (decision 1). Three names are
  taken (`WgScreen` is a screen, `WgEncounters` and `WgWeather` are nodes and
  resources): see decision 2.
- Each `var x: Object` holding a service gets that service's type. It may
  still be null (a service missing in a test, a link set late): the code
  that checks `!= null` today keeps checking.
- Each `x.call(&"method", …)` on a service becomes `x.method(…)`; each
  `x.get(&"maps")` becomes `x.maps`.
- What stays by name, on purpose (about 30 calls): a script's static
  `_prepare`, a hook's callable, an optional method a game's object may have
  (`has_method` first), a value read from data (`Dictionary.get`).
- A game's replacement service (`wildgrass/services/<name>`) already must
  extend the engine's (feature 0): it fits the typed field as it is.

### 2. One holder, one builder

- **`WgServices`**, a plain object with one typed field per service
  (`var party: WgPartyService`). It is the engine's services, together, with
  their types (decision 6).
- **The builder** (`WgServices.build(...)`) makes every service in order and
  links them: the order and the links are written **once**. The autoload and
  the tests' world both call it. Adding a service is one place; the two
  lists cannot drift.
- The autoload holds one `WgServices` and keeps its public names:
  `Wildgrass.party` is still `Wildgrass.party` (a read-only property giving
  `services.party`). The tests' world holds one too.
- Nothing is filled by name: a probe shows that Godot's `set()` silently
  refuses an object of the wrong type on a typed field (no message, the
  field stays as it was). A fill by name would hide the very mistakes this
  change is for.

### 3. The screens take their services typed

- The screen registry gives each screen the `WgServices` before
  `_on_open`; a screen reads `services.party`, typed. One way for all, not
  17 copies of `_service()`.
- A screen that opens another goes through the same registry, so it gets
  the same `WgServices`; a test puts its stand-ins in its world's
  `WgServices`.
- A screen's static `_prepare(services)` gets the `WgServices`, typed.

How, settled at step 3 (measured: 92 `_service(args, …)` reads in 20
screens, 20 keys, each a field of `WgServices`, `maker` being `pokemon`; no
`open()` of the engine, its Studio layer or the sample gives a screen
another object than the engine's own, only the tests do, with stand-ins):
- `WgScreen.services: WgServices`, set by the registry before the screen
  enters the tree (its `_ready` may read it), on `open()` and `reopen()`.
- The registry gets the `WgServices` from the builder and holds it weakly
  (the holder holds the registry). A registry made alone, with no
  `WgServices` (its own tests), gives none: there is no fallback to the
  autoload, which would hide a test's world behind the real engine.
- The arguments of `open()` carry what the screen shows (a Pokémon, a
  mode), never a service. A test puts its stand-in in its world's
  `services` (`_world.services.audio = recorder`), the stand-in extending
  the service.
- Gone (the API): the dictionaries of services handed to screens,
  `Wildgrass.menu.services`, `.party.screen_services`,
  `.battles.screen_services`, `.title.services`, `.debug.services` and the
  Pokédex screen's `services`; what a service read there for itself
  becomes a typed link the builder sets. `prepare_all()` takes no
  argument; `_prepare(services: WgServices)`.

### 4. It stays so

The engine's project turns two of Godot's warnings into errors:
`unsafe_method_access` and `unsafe_property_access` (a method or a property
called on a value with no known type). The project already does it for
`untyped_declaration`. A field typed `Object` again then breaks the parse
as soon as it is used by `.method()`. Godot cannot turn a warning on for one
folder only (its folder rules take a folder in or out for every warning at
once), so the setting holds for the whole project: the tests are typed too
(Ludovic's choice at step 5). A call by name (`call(&"…")`) is not caught by
Godot: a test reads the addon and fails on any `call`, `callv`,
`call_deferred` or `set` by a written name, or `get` of one with no default
(with one, it is a dictionary's), whatever the receiver is called; the kept
ones are listed, each with its reason, and a listed one gone fails too.

How many places these warnings flag beyond the services (values read from
JSON, `Variant`s) is measured at step 1; if they are many, decision 4.

**Measured at step 1** (every script of the addon loaded with the two
warnings as errors; a script whose dependency fails is not checked, so these
are at least): 414 places.
- 152 on a value typed `Object`, `RefCounted`, `Node` or another base
  class: mostly the links to services, which step 2 types.
- 262 on a `Variant`: a value read from a `Dictionary` or an `Array`
  (`entry.get(…).to_lower()`), 153 in the Studio layer, 109 in the engine.
  Each one becomes typed with a cast (`(entry.get(…) as String)`), or a
  typed local.

## Decisions for Ludovic

1. **`class_name` or `preload` constants.** Both pass the suite.
   - `class_name`: one global name per service (`WgPartyService`), the same
     in every file, in the editor's completion and docs, usable by a game
     (`var p: WgPartyService = Wildgrass.party`). 47 new public classes: the
     test of the public classes lists them. Proposed.
   - `preload` constants: no new global name, but each file names the
     service its own way (`_Party`, `_Spike_party`…), and a game must
     preload the engine's script to type it.
2. **The names.** Proposed: every service ends with `Service`
   (`WgPartyService`, `WgStoryService`, `WgScreenService`): no clash with
   the 168 classes that exist (`WgScreen`, `WgEncounters`, `WgWeather`),
   and a reader sees at once a service from a resource or a node. Else:
   the short name (`WgParty`), and a suffix only for the three taken.
3. **The tests' stand-ins.** About 10 classes in the tests stand in for one
   service without extending it (`FakeAudio`, `Sounds`, `FakeEvents`,
   `FakeTiles`…): a typed field refuses them. Proposed: each extends the
   service it stands for, as `ScriptedMaker` already does. The 4 `Services`
   classes of the Studio look tests stand in for the whole engine: they
   become a `WgServices` holding their stand-ins.
4. **The guard.** Proposed: the two warnings as errors, plus the test on
   `call(&"`. If the warnings flag too many places outside the services
   (step 1 measures), only the test.
5. **When.** Where the links by name are (calls and `get(&"…")` by area):
   events 199, the Studio layer 183, the party 81, the battles 57, all the
   rest about 50. The largest files: the Studio context 56, the engine's
   script context 43, the event runner 43, the battles 37, the Studio
   character 30. Each step of feature 33 adds links to the battles and the
   party. Proposed: now, before step 4. Else: after feature 33, or between
   two of its steps.
6. **The holder.** Proposed: `WgServices` (above), held by the autoload and
   by the tests' world, the autoload's names kept as read-only properties.
   Else: the autoload gets a `class_name` (`WgEngine`) and is itself the
   holder; but the tests' world is not the autoload, and making it one would
   build the whole engine (display, title, screens) in every test.

## Order

Each step leaves the suite green and the sample's judges at zero.

1. The `class_name`s, `WgServices` and its builder, the autoload and the
   tests' world on it; the guard's warnings measured. Done: 49 services get
   a class name (47 built by the builder, plus the data and the Studio
   layer, made by the autoload), `WgServices` holds and links the 47, the
   autoload and the tests' world call it.
2. The links, one area at a time, the uses by name going down at each: the
   small areas first (about 50); the party (81); the battles (57); the
   events and the scripts (199).
   Done: the engine's services (the Studio layer and the screens aside)
   name each service they hold by its class. What stays by name there, on
   purpose: a game's script (a script's `run` and `check`, the evolution
   checks), a status's optional `reset`, the data loader's catalogs (each
   its own class), and the screens a service opens, typed at step 3. A
   test's stand-in that goes into a typed link now extends its service
   (three sound recorders).
3. The screens: `services` given by the registry; the 17 copies removed.
   Done: no screen finds a service by name any more; the screens a service
   opens are cast to their class (`as WgPartyScreen`) and read typed. Calls
   and reads by name in the engine outside the Studio layer: 60 and 22 on
   `develop` after step 2, 19 and 14 now (a game's script, the catalogs,
   the static `_prepare`). The tests open a screen with what it shows only.
4. The Studio layer (183): it uses the engine's services, the engine never
   names it, so it comes after them. As large as the events.
   Done: 95 calls and 72 reads by name on `develop` after step 3, none and
   9 now, all on data or on the layer's own views: a particle's state read
   from Studio's file (5), a Studio view of a walker or of a Pokémon,
   asked for the one it shows (4). The look screens no longer read the
   dialogue's private config when theirs is missing: the builder always
   gives it. The tests' last stand-in for the events (`FakeEvents`) is
   gone: the test uses its world's events with a tiles stand-in that
   extends the service.
5. The guard on; the stand-ins of the tests.
   Done: the two warnings are errors in the engine's project; the addon and
   the tests read with none (414 places in the addon at step 1, at least
   297 in the tests, each typed). The stand-ins of the tests all extend
   their service. The guard test found 24 more uses by name that the steps
   before had left: the summary screen's ten calls on services it already
   held typed, the five catalogs the autoload read by name, three nodes
   reading the autoload by name (a walker, a flyer, a night light: they
   now cast it to its script), five properties set by name (an event
   command's message place and frame, weather, battle music, a script's
   wait) and a `has_method` on a typed service. Kept, 27, each listed with
   its reason: a game's script or node (its `run`, `check`, an optional
   method), a screen's static `_prepare`, a game's service built with its
   links, the traveller (any `Node2D`), the data loader's catalogs, a data
   resource's `id`, two of Godot's classes sharing a property with no class
   in common (a sprite's offset, a stream's loop), a game's text effect,
   the Studio layer's views, and two dictionaries keyed by `StringName`.
   Proved: an unsafe call or read planted in a script of the addon or in a
   test stops the run (exit not zero); a call by name planted on a
   service, on a service under another name, on the autoload, by `set` or
   by `call_deferred`, and a listed place gone, each fail the guard test.

## Rules

- Nothing changes for the player. The proof: the whole suite, unchanged in
  what it checks, and the sample's judges all at zero, with the engine
  copied fresh (its new `class_name`s seen by a project that never had
  them).
- **What changes for a game's code** (the API): 50 new global class names,
  the 49 services and `WgServices` (decision 2), and a screen or service
  given an object that does not extend the service it stands for is refused
  (it worked by name before). `Wildgrass.party` is read-only: a service is
  replaced by its project setting, before the build, or in
  `Wildgrass.services` (an assignment to `Wildgrass.party` is refused and
  logged as an error, on the `engine` channel, naming the project setting;
  none in the engine, its tests or the sample).
- The engine never gets a typed link to the Studio layer (feature 10 bis).
- A link that did not hold its service strongly (a `weakref`) keeps not
  holding it: the type changes, not who owns whom.
- No claim of speed without a measure.

## Tests

- The whole suite, at each step, exit 0, no leak.
- New: the builder builds every service and links each one (a field of
  `WgServices` left empty fails); a game's replacement service
  (`wildgrass/services/<name>`) still takes the place of the engine's; a
  screen has the registry's `WgServices` as it enters the tree, opened or
  opened again, and a registry made alone gives none and keeps none alive;
  the guard test fails on a call by name added anywhere in the engine,
  whatever the receiver is called, and on a kept place gone.
- The sample: every judge at zero after the last step, the real game
  played once.

## Not here

- The walker's states (seven booleans today): with the first new way to
  move (bicycle, surf…), as a state machine.
- Splitting the largest files (`studio_maps.gd`, 1 451 lines;
  `battle.gd`, 961).
