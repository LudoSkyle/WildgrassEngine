This page covers particles: a picture shown over a character for a while, such as an emotion ("!", "?", a heart), dust, or a splash, played tick by tick.

> **Example:** a trainer on Route 2 spots the player: a "!" pops up over the trainer's head with a sound, stays half a second, and goes, before the trainer walks up to the player.

## Principle

A particle is a `WgParticle` resource with three states, `enter`, `stay` and `leave`, each a `WgParticleState`: how many ticks it lasts (60 a second) and what happens on each tick. `Wildgrass.particles` (a `WgParticlesService`) shows one over a character.

- **It plays `enter`, then `stay`.** `stay` plays again and again while the character stays on the cell it was shown on; once the character has left it, `leave` plays. A state over that is not followed (a `leave` over) ends the particle, unless it loops.
- **An action can jump to another state** (`"state": &"leave"`): that is how a particle ends on its own.
- It is drawn among the walkers, sorted with them, on the cell where the character stood or was stepping to. It goes with its map, back at the title, and is not saved; a battle, over the map, leaves it.
- A character showing no picture (its `Sprite` hidden or missing) shows no particle.

## Particles of the ground

The ground shows particles by itself, set on its tiles ([Set up tiles](Set-up-tiles)):

- **A walker coming onto a cell** shows the particle its tile data `step_particle` names, at once, on that cell: as a step or a jump starts toward it. Four names: the one of the way the walker faces (down, left, right, up), as sand's prints.
- **A print** (`step_print` on) is left only by a walker whose `prints` are on: not by the player on a bike.
- **On water**, only a swimmer shows them.
- **A jump's landing** shows the cell's `landing_particle`, or the `movement` config's (`landing_particle`, [Make the player walk](Make-the-player-walk)); none if both are empty.
- **A walker put on a cell** (`place_at()`, a warp's arrival, a map shown) shows its cell's particle already in `stay`, silent.
- **Hidden walkers show none**, nor a walker whose `ground_particles` is off.

**Sets.** A tile's data `particles` names a set: its particles are read from `res://particles/<set>/<id>.tres` first, then from the default set, then from `res://particles/<id>.tres`. The default set is chosen by a story value, in the `particles` config (below). A swamp's puddle splashes mud where a road's puddle splashes water, both named `puddle`.

## Where things go

| What | Where | Format |
|---|---|---|
| A particle | `res://particles/<id>.tres` | `WgParticle` resource |
| Its picture | `res://graphics/particles/` (any path) | a picture (16×16 for an emotion), or a sheet cut by `rect` |
| Its sound | `res://audio/effects/` | an effect, named in its action |

The folder is the project setting *wildgrass/paths/particles*. A Studio project's particles (its emotions, dust, splashes) are written there by the import ([Studio: import a project](Studio-Import-a-project)).

## Steps

1. **Draw the picture.** A 16×16 "!" saved as `res://graphics/particles/exclamation.png`.
2. **Create the particle.** In the FileSystem dock, right-click `res://particles/`, *New Resource…*, choose `WgParticle`, save it as `exclamation.tres`.
3. **Make `enter`.** In `enter`, *New WgParticleState*. `ticks` `30` (half a second). In `actions`, one element per tick that does something (null for the others); element 0 a Dictionary:
   - `texture`: the picture;
   - `place`: `character` (it follows the character's feet);
   - `offset_y`: `24`, pixels above the feet;
   - `sound`: `exclamation`, an effect.
4. **Make `stay` end it.** In `stay`, a `WgParticleState`, `ticks` `1`, `actions` element 0 `{"state": &"leave"}`. In `leave`, a `WgParticleState` with `ticks` `1` and no action.
5. **Show it** over the trainer, a `WgWalker` of the map:

   ```gdscript
   Wildgrass.particles.show(trainer, &"exclamation")
   ```

   In an event script, `show_particle(number, &"exclamation")` does the same over a character of the event ([Write an event script](Write-an-event-script)).

The same particle built in code, for a quick try:

```gdscript
var enter := WgParticleState.new()
enter.ticks = 30
enter.actions = [{"texture": load("res://graphics/particles/exclamation.png"), "place": &"character", "offset_y": 24}]
var stay := WgParticleState.new()
stay.actions = [{"state": &"leave"}]
var exclamation := WgParticle.new()
exclamation.enter = enter
exclamation.stay = stay
exclamation.leave = WgParticleState.new()
Wildgrass.particles.show(trainer, exclamation)
```

## A state's fields

| `WgParticleState` field | Default | Meaning |
|---|---|---|
| `ticks` | `1` | its length, in ticks of 1/60 s |
| `loop` | off | over, it starts again from its first tick instead of ending |
| `actions` | none | one Dictionary or null per tick, done on that tick |

## The actions

Each action is a Dictionary of these keys, done in this order:

| Key | Value |
|---|---|
| `state` | the state it goes to from the next tick: `&"enter"`, `&"stay"`, `&"leave"` |
| `zoom` | its scale; 1: as drawn |
| `texture` | its picture, whole, its bottom centre on its place |
| `place` | `&"center"`: the bottom of the cell it was shown on (the default); `&"grass"`: the same, drawn under the character standing above it; `&"character"`: the character's feet, following it |
| `angle` | degrees, counterclockwise |
| `z` | drawn as if this many pixels lower than its character: over what stands below |
| `z_index` | its canvas depth, in place of its character's: below the ground tiles' (`-2` under a Studio map's `-1`), it shows only through their clear pixels |
| `offset_y`, `offset_x` | raised, moved left, in pixels |
| `opacity` | 0 to 255 |
| `sound` | an effect played: its name, or `[name, volume 0 to 100, pitch 100 as recorded]` |
| `player_sound` | the same, only when shown over the player |
| `wait` | ticks it stands still, its counter too |
| `chara` | its picture is a 4×4 character sheet: the cell its character shows |
| `rect` | the part of its picture shown, a `Rect2i`, its bottom centre on its place |

## The particles in code

| Call or field | Does |
|---|---|
| `show(walker, particle, options)` | shows `particle` (a `WgParticle`, or its id) over `walker`, its first tick at once; returns it, or null |
| `particle(id, set_name)` | the particle of `res://particles/<set_name>/<id>.tres`, else of `default_set()`'s, else of `res://particles/<id>.tres`, read once; null, logged, if none |
| `default_set()` | the set read when a cell names none, or lacks the particle; empty: none |
| `shown` | every particle shown, oldest first |
| `clear()` | ends every particle |

The `particles` config (`res://config/particles.json`) picks the default set:

| Field | Default | Meaning |
|---|---|---|
| `set_value` | none | the story value whose number, above 0, names the set; none, or 0: no default set |
| `set_format` | `%d` | the set's name from that number: `terrain_%d` and 2 read `res://particles/terrain_2/` |

`show()`'s options: `offset_y`, `offset_x`, added to those its actions set; `state`, the one it starts in (`&"enter"`).

## See also

- [Make an NPC move](Make-an-NPC-move): moving the trainer once the "!" is gone.
- [Play music and sounds](Play-music-and-sounds): the effects a particle plays.
