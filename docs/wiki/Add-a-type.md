This page covers types: a `WgType`, how hard it hits every other type, and how the engine reads it.

> **Example:** your game has Fire, Water and Grass. Fire hits Grass twice as hard and Water half as hard, and a Fire move on a Grass and Poison Pokémon still does twice the damage.

## Principle

A type is a `WgType` resource: its name, its colour, and a table of how hard it hits each defending type. `Wildgrass.types` (a `WgTypesService`) finds a type by id: one registered in code first, then `res://types/<id>.tres`, then a source you add. The engine ships no type: give it as many as your world has.

- A type it does not name in `damage` is hit at 1.
- Against a Pokémon of two types, the factors are multiplied: `2.0 × 1.0 = 2.0`.
- An unknown type is logged once and counts 1.
- The file name is the id; `name` is a label (words, or a translation key).
- Battles read the factors (see [Tune battles](Tune-battles)); forms name their types by id (see [Add a Pokémon](Add-a-Pokemon)).

## Where things go

| What | Where | Format |
|---|---|---|
| A type | `res://types/<id>.tres` | `WgType` resource |
| Its name | your translations | e.g. key `type.fire.name` |

The folder is the project setting *wildgrass/paths/types*.

## Steps

1. **Create the type.** In the FileSystem dock, right-click `res://types/`, *New Resource…*, choose `WgType`, save it as `fire.tres`.
2. **Name it.** `name`: `type.fire.name`; `color`: the colour your own screens draw it in (the engine's screens do not use it).
3. **Say how hard it hits.** In `damage`, add one entry per defending type that is not hit at 1:

   | Key | Value |
   |---|---|
   | `grass` | `2.0` |
   | `water` | `0.5` |
   | `fire` | `0.5` |
   | `rock` | `0.5` |

   `0.0` makes the defending type immune.
4. **Do the same for every type**, then name them in each form's `types`.
5. **Ask it** where your game needs it:

   ```gdscript
   var factor := Wildgrass.types.factor(&"fire", [&"grass", &"poison"])   # 2.0
   var fire := Wildgrass.types.find(&"fire")                               # a WgType
   var on_water := fire.factor_against(&"water")                           # 0.5
   ```

## The types in code

| Call | Does |
|---|---|
| `find(id)` | the `WgType`; null, logged once, if unknown |
| `has(id)` | true if known |
| `factor(attacking, defending)` | the factors against each id of `defending` (an Array), multiplied |
| `ids()` | every id known, nothing read |
| `all()` | every type, read, by id |
| `register(type)` | a type made in code; it wins over a file |
| `add_source(read, ids)` | types from elsewhere: `read(id) -> WgType` (or null), `ids() -> Array` |

On a `WgType`: `id`, `name`, `color`, `damage` (`{defending id: factor}`), `factor_against(defending)`.

## See also

- [Add a Pokémon](Add-a-Pokemon): a form's `types`.
- [Add a move](Add-a-move): a move's `type`.
- [Studio: import a project](Studio-Import-a-project): a Studio project's types become these resources.
