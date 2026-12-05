# Feature 0 bis — Services that know each other's types

Status: proposed, for Ludovic.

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
| Service scripts with a `class_name` | 0 |
| Fields holding another service, typed `Object` | 112, in 37 files |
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

### 2. One builder

The order of the services and their links are written **once**, in a
builder (`core/services/services_builder.gd`). The autoload and the tests'
world both call it. Adding a service is one place; the two lists cannot
drift.

The builder fills the services into an object that has a typed field per
service (the autoload, the tests' world). The autoload keeps its public
names: `Wildgrass.party` is still `Wildgrass.party`.

### 3. The screens take their services typed

A screen declares the services it uses as typed fields (`var party:
WgPartyService`). The screen registry fills them as it opens the screen:
from the open's arguments if given there (a test, a screen opening
another), else from the engine. One function in `WgScreen`, not 17 copies.
A screen's `_prepare(services)` gets the autoload typed.

### 4. It stays so

The engine's project turns two of Godot's warnings into errors for
`addons/wildgrass`: `unsafe_method_access` and `unsafe_property_access` (a
method or a property called on a value with no known type). The project
already does it for `untyped_declaration`. A field typed `Object` again
then breaks the parse as soon as it is used by `.method()`. A call by name
(`call(&"…")`) is not caught by Godot: a test reads the addon and fails on
`call(&"` or `get(&"` on a service's name, the 30 kept ones listed.

How many places these warnings flag beyond the services (values read from
JSON, `Variant`s) is measured at step 1; if they are many, decision 4.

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
3. **The tests' stand-ins.** 14 classes in the tests stand in for a service
   without extending it (`FakeAudio`, `Sounds`, `Services`, `FakeEvents`,
   `FakeTiles`…). A typed field refuses them. Proposed: each extends the
   service it stands for (as `ScriptedMaker` already does); about 14 small
   changes.
4. **The guard.** Proposed: the two warnings as errors, plus the test on
   `call(&"`. If the warnings flag too many places outside the services
   (step 1 measures), only the test.
5. **When.** Proposed: now, before step 4 of feature 33: the battles are the
   largest user of the links by name (`battles.gd`, `battle_screen.gd`), and
   each step of the battles adds more. Else: between two steps of feature 33.

## Order

Each step leaves the suite green and the sample's judges at zero.

1. The `class_name`s, the builder, the tests' world on it; the guard's
   warnings measured.
2. The links, one area at a time: walking and maps; events and scripts;
   bag, party and Pokémon; battles; the rest. The `call(&"` count goes down
   at each.
3. The screens: the one function in `WgScreen`; the 17 copies removed.
4. The guard on; the stand-ins of the tests.
5. The Studio layer's own links (its context, its character, its bag…),
   last: it uses the engine's services, the engine never names it.

## Rules

- No behaviour changes. The proof: the whole suite, unchanged in what it
  checks, and the sample's judges all at zero, with the engine copied fresh
  (its new `class_name`s seen by a project that never had them).
- The engine never gets a typed link to the Studio layer (feature 10 bis).
- A link that did not hold its service strongly (a `weakref`) keeps not
  holding it: the type changes, not who owns whom.
- No claim of speed without a measure.

## Tests

- The whole suite, at each step, exit 0, no leak.
- New: the builder builds every service of the settings and links each one
  (a service missing in the list fails); a screen gets its services from
  the arguments, else from the engine; the guard test fails on a call by
  name added to a service.
- The sample: every judge at zero after the last step, the real game
  played once.

## Not here

- The walker's states (seven booleans today): with the first new way to
  move (bicycle, surf…), as a state machine.
- Splitting the largest files (`studio_maps.gd`, 1 451 lines;
  `battle.gd`, 961).
