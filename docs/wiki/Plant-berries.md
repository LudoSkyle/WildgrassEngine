This page covers berry trees: making a berry plantable, placing soft soil on a map, planting, growing, watering and picking, and how trees look.

> **Example:** behind the Berry Master's house lie four patches of soft soil. The player plants an Oran Berry; sixteen hours later it bears two to five berries, more if it was watered with the Wailmer Pail at each stage.

## Principle

`Wildgrass.berries` (a `WgBerriesService`) keeps each tree by **place**: a map's id and the name of an event on it. A tree is saved with the game (part `berries`).

- A tree goes through five stages: 0 planted, 1 sprouting, 2 taller, 3 in bloom, 4 grown (`WgBerriesService.GROWN`). Each stage lasts `growth_hours × 15` minutes of the game's time: the four stages take `growth_hours`.
- **The game's time** is `Wildgrass.daytime.minutes()`: the player's clock by default, so trees grow while the game is shut; the game's own minutes with the `daytime` config's `source` set to `game` (see [Set up day and night](Set-up-day-and-night)). Nothing runs per minute: a stage is worked out when it is read.
- **Watering:** a tree is dry when never watered, or watered `drain_hours × 60` minutes ago or more. Watering counts once per stage.
- **Picking** a grown tree gives `min_yield + (max_yield − min_yield) × stages watered / 4` berries (whole numbers) and leaves the soil empty. A bag that cannot hold them all takes none.
- **The look** follows by itself on the map shown and its neighbours: the berries config's `planted_sheet` at stage 0, then the berry's sheet, its row by stage. Empty soil shows nothing.
- The engine gives the steps; your soil's event says the words.

## Where things go

| What | Where | Format |
|---|---|---|
| A berry | `res://items/<id>.tres` | `WgItem` with `data.berry` |
| The sheets | `res://config/berries.json` or `.tres` | `WgBerriesConfig`: `planted_sheet`, `sheets` |
| A planted berry's look | e.g. `res://graphics/characters/berry_planted.png` | character sheet, 4×4: 4 columns of frames, rows down, left, right, up |
| A berry tree's look | e.g. `res://graphics/characters/berry_155.png` | character sheet, 4×4; row 1 (down) sprouting, 2 (left) taller, 3 (right) in bloom, 4 (up) grown |
| Soft soil | the map scene | a `WgEvent` with a script |
| The watering can's words | your translations | keys `wg.berries.damp`, `wg.berries.dry` (a yes/no question), `wg.berries.watered`, `wg.bag.no_effect` |

## Steps

1. **Make the berry.** Create a `WgItem` (see [Add an item](Add-an-item)): `id` `oran_berry`, `pocket` `berries`, and in `data`:

   ```json
   {
       "number": 155,
       "berry": {"growth_hours": 16, "drain_hours": 7, "min_yield": 2, "max_yield": 5}
   }
   ```

   An item with `data.berry` is a berry: it can be planted. Without `growth_hours`, a tree is grown at once.
2. **Draw the trees.** Write `res://config/berries.json`; `{number}` is the berry's `data.number`, `{id}` its id:

   ```json
   {
       "planted_sheet": "res://graphics/characters/berry_planted.png",
       "sheets": "res://graphics/characters/berry_{number}.png"
   }
   ```

   Empty (the default), nothing shows. A sheet missing is logged once.
3. **Place soft soil.** In the map scene, add a `WgEvent` (see [Add an event](Add-an-event)), named for good: its name is the place (`Soil1`). Give it a `WgCharacterSprite` child named `Sprite` (the event's `sprite` node, which shows the tree), a page triggered by the action key with no sheet, and turn on the event's `invisible_blocker` so the player faces it even when it shows nothing.
4. **Write its script.** Add a `WgEventScript` command to the page with these lines:

   ```gdscript
   var map_id := Wildgrass.maps.current_id
   var place := str(this.name)
   var stage := Wildgrass.berries.stage(map_id, place)
   if stage < 0:
   	if await ask("It's soft soil. Plant a berry?", ["Yes", "No"]) == 0:
   		var shown := Wildgrass.screens.open(&"bag", {"mode": &"plant", "pockets": [&"berries"]}) as WgBagScreen
   		if shown != null and not shown.is_closed():
   			await shown.closed
   		if shown != null and not shown.result.is_empty() and Wildgrass.bag.remove(shown.result):
   			Wildgrass.berries.plant(map_id, place, shown.result)
   elif stage < WgBerriesService.GROWN:
   	await say("A berry is growing here.")
   else:
   	var count := Wildgrass.berries.take(map_id, place)
   	if count < 0:
   		await say("The bag is full.")
   	else:
   		Wildgrass.audio.play(&"berry")
   		await say("You picked %d berries!" % count)
   ```

   The bag's `plant` mode accepts only berries; `plant()` does not take the berry from the bag: the script does. Indent the script's lines with tabs.
5. **Give a watering can.** An item of `kind` `watering_can`, `usable` on, `consumed` off. Used from the bag facing a tree that grows, it asks `wg.berries.dry` and waters it, or says `wg.berries.damp`; facing nothing, `wg.bag.no_effect`. It is never used up.
6. **Set trees at the start** of a new game, e.g. a grown one by the lab:

   ```gdscript
   Wildgrass.berries.set_tree(&"route_1", "Soil1", &"oran_berry")      # grown
   Wildgrass.berries.set_tree(&"route_1", "Soil2", &"sitrus_berry", 3) # in bloom
   ```

## The berry's data

`data.berry` of the item:

| Key | Meaning |
|---|---|
| `growth_hours` | the hours from planted to grown; 0 or none: grown at once |
| `drain_hours` | the hours a watering keeps the soil damp |
| `min_yield` | the berries of a tree never watered (1 if missing) |
| `max_yield` | the berries of a tree watered at each of its four stages |

## The trees in code

| Call on `Wildgrass.berries` | Does |
|---|---|
| `plant(map_id, place, berry)` | a tree at stage 0, from now; false (logged) if it is not a berry |
| `set_tree(map_id, place, berry, stage)` | a tree at `stage` (4 by default), growing from now |
| `stage(map_id, place)` | 0 to 4; -1 for soil |
| `berry(map_id, place)` | the berry growing, or `&""` |
| `is_dry(map_id, place)`, `water(map_id, place)` | `water()` is false when nothing grows there or it is damp |
| `yield_of(map_id, place)` | the berries it would give |
| `take(map_id, place)` | puts them in the bag silently (no `given`, no jingle: the script says it): how many; 0 if not grown; -1 if they do not fit (nothing taken) |
| `use_watering_can(id)` | the watering can's use from the bag |
| `show_maps()` | shows every tree of the maps shown again |
| `reset()` | no tree |

Signal `changed(map_id, place)`: a tree was set, planted, watered or taken. The variables `damp_text`, `dry_text`, `watered_text`, `no_effect_text` name other keys; `texture_of`, a function given a path, loads the sheets your way.

## Check it

`Wildgrass.daytime.forced_minutes` (not saved; -1: off) replaces the game's minutes: push it forward to watch a tree grow while standing next to it.

## See also

- [Add an item](Add-an-item): the berry and the watering can.
- [Make an item usable](Make-an-item-usable): `watering_can` and the other kinds.
- [Set up the bag](Set-up-the-bag): the `plant` mode and the Berries pocket.
- [Write an event script](Write-an-event-script): `this`, `ask`, `say`.
- [Studio: import a project](Studio-Import-a-project): a Studio project's berry trees and words run as they are.
