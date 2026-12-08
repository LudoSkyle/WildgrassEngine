This page covers ribbons: a `WgRibbon`, giving one to a Pokémon, and the title it gives.

> **Example:** the player's Pikachu wins the Bell Town contest and gets the Champion Ribbon; on the summary's Ribbons page its line reads "Title: Pikachu the Champion", and the player makes it the title Pikachu wears.

## Principle

A ribbon is a `WgRibbon` resource: its name, description, picture and the title it gives. `Wildgrass.ribbons` (a `WgRibbonsService`) finds one by id: registered in code first, then `res://ribbons/<id>.tres`, then a source you add. Every ribbon is read once while the title shows. The engine ships none.

- A Pokémon wears ribbons by id, in the order given (`WgPokemon.ribbons`), each once. One of them may be its title (`title_ribbon`). Both are saved with the Pokémon.
- A ribbon with an empty `title` gives no title.
- `name`, `description` and `title` are labels (words, or translation keys).
- The summary shows the Ribbons page only when the `summary` config's `ribbons_page` is on (off by default; never in a battle). An unknown ribbon shows its id.
- Its picture is read the first time it shows: give it as `picture`, or as a file path in `picture_path` (then the path is saved, not the picture).

## Where things go

| What | Where | Format |
|---|---|---|
| A ribbon | `res://ribbons/<id>.tres` | `WgRibbon` resource |
| Its picture | e.g. `res://graphics/interface/ribbons/champion_ribbon.png` | PNG (one ribbon) |
| The Ribbons page | `res://config/summary.json` | `"ribbons_page": true` |

The folder is the project setting *wildgrass/paths/ribbons*.

## Steps

1. **Create the ribbon.** In the FileSystem dock, right-click `res://ribbons/`, *New Resource…*, choose `WgRibbon`, save it as `champion.tres`.
2. **Set its texts:** `name` `ribbon.champion.name`, `description` `ribbon.champion.description`, `title` `ribbon.champion.title` ("the Champion"). Leave `title` empty for a ribbon that gives none.
3. **Give it its picture:** drag the PNG onto `picture`, or write its path in `picture_path`.
4. **Show the Ribbons page.** In `res://config/summary.json`:

   ```json
   { "ribbons_page": true }
   ```

5. **Give it** when the player wins:

   ```gdscript
   var pikachu := Wildgrass.party.at(0)
   if pikachu.add_ribbon(&"champion"):         # false if it wears it already
       pikachu.title_ribbon = &"champion"       # or let the player choose it on the summary
   ```

## On a Pokémon

| Call | Does |
|---|---|
| `add_ribbon(id)` | gives it once; false if it wears it already |
| `remove_ribbon(id)` | takes it off, and its title with it |
| `has_ribbon(id)` | true if it wears it |
| `ribbons` | the ids it wears, in order |
| `title_ribbon` | the ribbon whose title it carries; empty: none |

On the summary's Ribbons page, confirm picks a ribbon; confirm again makes it the title, or takes the title back. See [Show the party and summary](Show-the-party-and-summary).

## The ribbons in code

| Call | Does |
|---|---|
| `find(id)` | the `WgRibbon`; null, logged once, if unknown |
| `has(id)` | true if known |
| `register(ribbon)` | a ribbon made in code; it wins over a file |
| `add_source(read, ids)` | ribbons from elsewhere: `read(id) -> WgRibbon` (or null), `ids() -> Array` |

On a `WgRibbon`: `id`, `number`, `name`, `description`, `title`, `picture`, `picture_path`, `gives_title()`.

## See also

- [Show the party and summary](Show-the-party-and-summary): the Ribbons page and the `summary` config.
- [Studio: import a project](Studio-Import-a-project): a Studio project's ribbons become these resources.
