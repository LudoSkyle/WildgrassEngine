This page covers games with two heroes or more played in turn: switching from one to the other, each keeping their own bag, money, party, trainer, look and Pokédex, and Pokémon taken away by the story then given back.

> **Example:** your story follows Brendan, then May. When the chapter changes, an event switches to May: Brendan's bag, Pokémon and badges are put away, May starts with her own (nothing the first time). Later, a villain steals two of May's Pokémon; she gets them back at the end of the chapter.

## Principle

`Wildgrass.protagonists` (`WgProtagonistsService`) keeps each protagonist's parts while another is played. A switch sets each part of the one played aside under their name, then takes back what was set aside under the other's. A protagonist never played starts new: an empty bag, no money, no Pokémon, a new trainer (default names, a new id, no badge), the player's own sheet, an empty Pokédex.

- **What switches**: six parts, `bag` (the items, the registered keys and favourites), `money`, `party`, `trainer` (names, gender, id, badges, start date), `look` (the player's sheets, see [Change the player's look](Change-the-player-look)) and `pokedex`; and any part your game adds.
- **What stays shared**: the PC's boxes and [items](Store-items-at-the-PC), the [mystery gifts](Give-mystery-gifts) received, the day care, the story's flags and values, the quests, the clock and its play time, the map. Pokémon left in the PC are there for everyone, as in the reference.
- **The one played** is a story value, `protagonist` by default: unset, the one played is named `""`. Conditions read it like any value: `protagonist = may` (see [Set story flags](Set-story-flags)).
- **Saved** with the game, in its `protagonists` part (what is set aside) and its `story` part (the one played).

## Where things go

| What | Where | Format |
|---|---|---|
| The one played | the story value `protagonist` (the service's `current_value`) | a text |
| What is set aside | the saved game, part `protagonists` | `{"set_aside": {"may": {"bag": …, "party": …}}}` |
| A switch | an event's script, or your code | `protagonists.switch_to("may")` |

## Steps

1. **Switch** in an event's script (see [Write an event script](Write-an-event-script)), or anywhere in code:

   ```gdscript
   # In an event's script.
   protagonists.switch_to("may")
   # In code.
   Wildgrass.protagonists.switch_to("may")
   ```

   It returns false, doing nothing, if May is played already.
2. **Switch back** the same way: `protagonists.switch_to("brendan")`. The first protagonist is named `""` until a switch names them; to name them from the start, set the story value at a new game: `Wildgrass.story.set_value(&"protagonist", "brendan")`.
3. **Switch only some parts**: the parts left out stay with whoever plays.

   ```gdscript
   # The bag and the money are shared; the rest switches.
   protagonists.switch_to("may", [&"party", &"trainer", &"look", &"pokedex"])
   ```

4. **Take Pokémon away**, then give them back:

   ```gdscript
   # The party's first and third Pokémon, kept under "stolen".
   protagonists.take_pokemon([0, 2], "stolen")
   # Later: each back in the party, else in a box.
   protagonists.give_back_pokemon("stolen")
   ```

   Pokémon given back are not caught again: the Pokédex's counts do not change. One with nowhere to go (party and boxes full) stays kept, logged. `take_pokemon(indexes, name, false)` takes them away for good.
5. **Switch your own state too** (your game's quests, a second wallet): add a part with the save's three callables.

   ```gdscript
   Wildgrass.protagonists.add_part(&"diary", diary.state, diary.restore, diary.reset)
   ```

## Parts one at a time

`set_aside(name, parts)` and `take_back(name, parts)` are what a switch does, one side at a time, without changing the one played:

```gdscript
# The party leaves for a while, then comes back.
Wildgrass.protagonists.set_aside("before_the_trial", [&"party"])
Wildgrass.protagonists.take_back("before_the_trial", [&"party"])
```

- A part never set aside under that name is left as it is.
- Taking back a party while the player has one sends that one to the PC first. If the boxes cannot hold it, nothing moves, the party stays set aside, and it is logged.
- Pokémon taken away with `take_pokemon(indexes, name)` are the party set aside under `name`: `take_back(name, [&"party"])` takes them back as the party.

## Conditions

| Condition | True when |
|---|---|
| `protagonist = may` | May is played |

## In code

On `Wildgrass.protagonists`:

| Member | Meaning |
|---|---|
| `switch_to(to, parts := []) -> bool` | sets the parts of the one played aside, takes back `to`'s, makes `to` the one played; every part when `parts` is empty; false if `to` is played already |
| `current() -> String` | the name of the one played |
| `set_aside(name, parts := [])` | each part kept under `name`, a new one left in its place |
| `take_back(name, parts := []) -> bool` | each part kept under `name` put back and forgotten; true if one was |
| `has(name) -> bool`, `parts_of(name) -> Array[StringName]` | what is set aside under `name` |
| `take_pokemon(indexes, name := "", keep := true) -> Array[WgPokemon]` | the party's Pokémon at `indexes` taken out, kept under `name` |
| `pokemon_of(name := "") -> Array[WgPokemon]` | the Pokémon kept under `name` as their party, each read anew: changing one changes nothing kept |
| `give_back_pokemon(name := "") -> int` | the Pokémon kept under `name` back in the party, else a box; how many |
| `add_part(name, state, restore, reset) -> bool`, `part_names()` | a part of your own; false if the name is taken |
| `current_value` | the story value holding the one played; `protagonist` |
| signal `switched(from, to)` | after `switch_to()` |
| signal `parts_changed` | after a switch, `set_aside()`, `take_back()`, `take_pokemon()` keeping them, or `give_back_pokemon()` |

The engine's parts are named by constants: `WgProtagonistsService.BAG`, `MONEY`, `PARTY`, `TRAINER`, `LOOK`, `POKEDEX`.

## In a Studio project

Studio's scripts call the reference's words; written by hand (see [Studio: write scripts by hand](Studio-Write-scripts-by-hand)), the keyword arguments are a Dictionary last:

| Ruby | GDScript |
|---|---|
| `switch_player("brendan", "may")` | `switch_player("brendan", "may")` |
| `switch_player("brendan", "may", switch_bag: false)` | `switch_player("brendan", "may", {"switch_bag": false})` |
| `switch_player_safe("may")` | `switch_player_safe("may")` |
| `steal_pokemon([0, 1], "thief")`, `retrieve_stolen_pokemon("thief")` | the same |
| `empty_and_save_bag("x")`, `retrieve_saved_bag("x")` (and `_party`, `_trainer`, `_pokedex`, `_money`, `_appearance`) | the same |

- The one played is Studio's variable 51 (`Current_Player_ID`): `switch_player_safe` reads it (0 or unset counts as 1) and writes `to` there, a number staying a number.
- A name is any value: `1` and `"1"` are the same protagonist. No name (`nil`, `null`) is one unnamed place.
- After a change of parts, variables 1 (the trainer's id), 2 and 3 (the species seen and caught) are written again.
- Not handled: the reference's `combine_with_saved_bag`, `combine_with_saved_pokedex` and `combine_with_saved_money`. Add the items with `bag.add`, mark the Pokédex with `pokedex.see` and `catch`, give the money with `bag.add_money`.

## Check it

Give the player a potion, then run `protagonists.switch_to("may")`: the bag is empty. Run `protagonists.switch_to("")`: the potion is back. Save and load between the two: the same.

## See also

- [Give the player a Pokémon](Give-the-player-a-Pokemon), [Use the PC](Use-the-PC): the party and the shared PC.
- [Give badges](Give-badges): the trainer's badges, switched with the trainer.
- [Save the game](Save-the-game): the parts of a saved game.
