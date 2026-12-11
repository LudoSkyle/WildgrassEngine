This page covers the boxes: where a Pokémon goes when the party is full, the `boxes` config, and `Wildgrass.boxes` in code.

> **Example:** the player catches a seventh Pokémon on Route 3. The party holds six, so the Pokémon goes to box 1, healed, and the game can later take it out to swap it with one of the party.

## Principle

`Wildgrass.boxes` (a `WgBoxesService`) holds the Pokémon the party has no room for: 15 boxes of 30 by default. A Pokémon received (`Wildgrass.party.receive()`, a caught Pokémon, a quest's or a script's gift) goes to a box only when the party is full.

- It goes to the **current box**, else the first box with room, which becomes the current box. With every box full, a new box is made, unless the config's `grows` is off: then the Pokémon has nowhere to go (and a ball is refused in battle).
- A stored Pokémon is fully healed, unless the config's `heal_stored` is off.
- The boxes are saved with the game (part `boxes`). A stored Pokémon is kept as its saved data and made the first time it is asked for: a save with hundreds stored loads as fast as one with none.
- Each box has a name (the config's, until renamed) and a wallpaper: a new game's box *n* starts on wallpaper *n*, a box added on the first.
- The engine has no PC screen yet (feature 37 will add one): the service already moves, names, decorates, adds, removes and sorts, so your game shows the boxes and moves Pokémon with the calls below.

## Where things go

| What | Where | Format |
|---|---|---|
| How many boxes, their size and names | `res://config/boxes.json` or `.tres` | `WgBoxesConfig` |
| The boxes' names | your translations | the labels of `names`; else `wg.box.name` with `{number}` ("Box 1") |

## Steps

1. **Set the boxes** in `res://config/boxes.json`, only what you change:

   ```json
   {
   	"count": 8,
   	"size": 30,
   	"names": ["box.home", "box.garden"],
   	"grows": false,
   	"heal_stored": true,
   	"current_value": "current_box"
   }
   ```

2. **Give Pokémon with `receive()`**: it stores by itself when the party is full (see [Give the player a Pokémon](Give-the-player-a-Pokemon)).
3. **Take one out** to put it in the party:

   ```gdscript
   if not Wildgrass.party.is_full():
   	var stored := Wildgrass.boxes.take(0, 3)   # box 1, its fourth place; null if empty
   	if stored != null:
   		Wildgrass.party.add(stored)
   ```

4. **Put one back**, from the party into an empty place:

   ```gdscript
   var leaving := Wildgrass.party.remove(2)   # the third of the party
   if not Wildgrass.boxes.put(0, 5, leaving):   # box 1, its sixth place
   	Wildgrass.party.add(leaving)   # taken: give it back
   ```

5. **Show what a box holds** in your own screen: `name(box)`, `wallpaper(box)`, `filled(box)`, `at(box, slot)` for each slot of `size()`.

## The `boxes` config

| Field | Meaning | Default |
|---|---|---|
| `count` | how many boxes at a new game | `15` |
| `size` | how many Pokémon a box holds | `30` |
| `names` | each box's name, a label; past them, `wg.box.name` with its `number` | `[]` |
| `grows` | a new box when all are full; off: the Pokémon has nowhere to go | `true` |
| `heal_stored` | a Pokémon stored or put in a box is fully healed | `true` |
| `wallpapers` | how many wallpapers a box may take | `16` |
| `current_value` | story value that gets the current box's index; empty: none | `""` |
| `battle_boxes`, `battle_size` | how many battle boxes, a third view of the PC, and how many Pokémon each holds; named `wg.box.battle_name` with their `number` | `0`, `6` |

## The boxes in code

| Call | Does |
|---|---|
| `store(pokemon)` | stores it as above; its box, or -1 if none had room |
| `can_store()` | a box has room, or a new one can be made |
| `take(box, slot)` | takes it out; null if empty |
| `put(box, slot, pokemon)` | into an empty place, healed as `store`; false if taken or no place |
| `swap(box, slot, other_box, other_slot)` | the two places exchange what they hold, empty or not |
| `at(box, slot)` | the Pokémon there, left in; null if empty |
| `filled(box)` | how many it holds |
| `count()`, `size()` | how many boxes now (the config's, or more once grown); places a box |
| `name(box)` | its name as shown |
| `rename(box, name)` | names it; `""`: the config's name again |
| `wallpaper(box)`, `set_wallpaper(box, n)` | its wallpaper, 1 to `wallpapers` |
| `add_box(name)` | a new box after the last (`""`: the config's name); its index |
| `remove_box(box)` | removes it, if empty and not the last left; false otherwise |
| `sort(box)`, `sort_all()` | packs the box (or every box) by the Pokédex shown, then species, then form |
| `current` | the box stored to first; set it to choose |
| `battle_count()`, `battle_size()`, `battle_name(box)` | the battle boxes: how many, places each, a name |
| `battle_at`, `battle_take`, `battle_put`, `battle_swap` | as `at`, `take`, `put`, `swap`, in the battle boxes |
| `current_battle` | the battle box shown last |
| `config()` | the `WgBoxesConfig` |

Signal `changed`: a Pokémon came or left.

## See also

- [Give the player a Pokémon](Give-the-player-a-Pokemon): `receive()` and the party config's `stored_flag`.
- [Make an item work in battle](Make-an-item-work-in-battle): a ball thrown with nowhere to put the Pokémon.
- [Save the game](Save-the-game): the `boxes` part, with the names, wallpapers and how many boxes.
