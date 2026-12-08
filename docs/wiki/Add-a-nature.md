This page covers natures: a `WgNature`, the stats it raises and lowers, and how a Pokémon gets one.

> **Example:** an Adamant Pikachu has 10% more Attack and 10% less Special Attack; its summary shows Attack in red with ▲ and Sp. Atk in blue with ▼.

## Principle

A nature is a `WgNature` resource: a number, a name, and a percent for each stat it changes. `Wildgrass.natures` (a `WgNaturesService`) finds one by id: registered in code first, then `res://natures/<id>.tres`, then a source you add. The engine ships no nature.

- **A Pokémon keeps its nature as a number**, not an id. Made without one given, it draws a number from its code, takes it modulo the count of natures, then the nature of that number. So **number your natures 0, 1, 2… with no gap**: a number no nature has is logged and leaves the stats unchanged.
- A stat it does not name is at 100%. HP never changes.
- `name` is a label (words, or a translation key).
- `liked_flavor` and `disliked_flavor` are kept for your game: nothing in the engine reads them yet.

## Where things go

| What | Where | Format |
|---|---|---|
| A nature | `res://natures/<id>.tres` | `WgNature` resource |
| Its name | your translations | e.g. key `nature.adamant.name` |

The folder is the project setting *wildgrass/paths/natures*.

## Steps

1. **Create the nature.** In the FileSystem dock, right-click `res://natures/`, *New Resource…*, choose `WgNature`, save it as `adamant.tres`.
2. **Number it.** `number`: `3`. Every nature has its own number from 0 up, none missing.
3. **Name it:** `name` `nature.adamant.name`.
4. **Set its stats.** In `stats`, `attack` `110` and `special_attack` `90`. Keys: `attack`, `defense`, `speed`, `special_attack`, `special_defense` (`WgNature.STATS`); values 90, 100 or 110. A neutral nature (Hardy) has none.
5. **Set its flavors**, if your game uses them: `liked_flavor` `spicy`, `disliked_flavor` `dry` (`spicy`, `dry`, `sweet`, `bitter`, `sour`; empty: none).
6. **Give it** to a Pokémon made in code, by id or by number:

   ```gdscript
   var pikachu := Wildgrass.pokemon.make(&"pikachu", 5, {"nature": &"adamant"})
   var nature := pikachu.nature_data()           # the WgNature
   var attack_percent := nature.factor(&"attack") # 110
   ```

## The natures in code

| Call | Does |
|---|---|
| `find(id)` | the `WgNature`; null, logged once, if unknown |
| `of_number(number)` | the nature of that number; null, logged, if none |
| `count()` | how many natures there are |
| `has(id)` | true if known |
| `ids()` | every id known, nothing read |
| `all()` | every nature, read, by number then id |
| `register(nature)` | a nature made in code; it wins over a file |
| `add_source(read, ids)` | natures from elsewhere: `read(id) -> WgNature` (or null), `ids() -> Array` |

On a `WgNature`: `factor(stat)`, the percent for that stat (100 if not named).

## See also

- [Give the player a Pokémon](Give-the-player-a-Pokemon): the `nature` option and the stats.
- [Show the party and summary](Show-the-party-and-summary): the colours of the raised and lowered stats.
- [Studio: import a project](Studio-Import-a-project): a Studio project's natures become these resources.
