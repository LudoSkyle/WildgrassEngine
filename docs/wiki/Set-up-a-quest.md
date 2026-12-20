This page covers quests: making one, starting it, counting its objectives, failing it, giving its rewards, and showing its news over the map.

> **Example:** an old man in Bell Town asks the player to bring back his lost bell. The player finds it on Route 2, talks to him again, and receives 500 money and three Potions.

## Principle

A quest is a `WgQuest` resource: a list of objectives and a list of earnings. `Wildgrass.quests` (a `WgQuestsService`) keeps each quest's state (active, finished, failed) and the progress of each objective, and saves them with the game.

- A quest **finishes the moment its last objective is done**. Nothing counts before `start()`.
- An objective is done by hand (`complete()`, `add()`), or **recorded** by the engine: picking up an item, seeing, beating or catching a Pokémon, taking in an egg.
- The earnings are given by `claim()`, once, when the game decides (usually when the player talks to the quest giver).
- A banner tells over the map each quest started, finished or failed.

## Where things go

| What | Where | Format |
|---|---|---|
| A quest | `res://quests/<id>.tres` | `WgQuest` resource |
| The banner's look | `res://config/quest_banner.json` or `.tres` | `WgQuestBannerConfig` |
| The banner's words | your translations | keys `wg.quests.started`, `wg.quests.finished`, `wg.quests.failed` |
| The banner's sound | `res://config/audio.json` | the role `quest_progression` |

The folder is the project setting *wildgrass/paths/quests*.

## Steps

1. **Create the quest.** In the FileSystem dock, right-click `res://quests/`, *New Resource…*, choose `WgQuest`, save it as `bell.tres`. Set:
   - `id`: `bell`, the name code and conditions use;
   - `name` and `description`: text keys your translations give (`quest.bell.name`);
   - `primary`: on for a main quest, off for a side one.
2. **Add its objectives.** In `objectives`, add one `WgQuestObjective` per thing to do:

   | Field | Meaning | Bell example |
   |---|---|---|
   | `kind` | what is counted | `obtain_item` |
   | `target` | what it is counted toward; empty: anything | `bell` |
   | `amount` | how many make it done | `1` |
   | `hidden` | counts for nothing until revealed | off |
   | `conditions` | for a Pokémon: `number`, `types`, `nature`, `min_level`, `max_level`, `level` | |

   A second objective, `speak_to`, done by hand when the player talks to the old man.
3. **Add its earnings.** In `earnings`, add one `WgQuestEarning` per reward:

   | `kind` | `args` |
   |---|---|
   | `money` | `[500]` |
   | `item` | `["potion", 3]` |
   | `pokemon` | `["eevee", 10]`, or `[{"species": "eevee", "level": 10, "shiny": true}]` |
   | `egg` | `["togepi"]` |

4. **Start it** when the old man asks:

   ```gdscript
   Wildgrass.quests.start(&"bell")
   ```

5. **Let the engine count**, or count by hand. Picking up the bell anywhere counts toward `obtain_item` / `bell` by itself. When the player comes back:

   ```gdscript
   Wildgrass.quests.complete(&"bell", 1)    # objective 1, speak_to, is done
   if Wildgrass.quests.is_finished(&"bell"):
       Wildgrass.quests.claim(&"bell")      # 500 money and three Potions, once
   ```

6. **Make the story follow it.** In any condition (`WgShowIf`, a talk's `states`, an event page):
   - `quest:bell`: finished;
   - `quest_active:bell`: started, not finished yet;
   - `quest_failed:bell`: failed.

## What the engine records by itself

| `kind` | Recorded when | `target` |
|---|---|---|
| `obtain_item` | an item enters the bag | the item id |
| `see_pokemon` | a wild or trainer's Pokémon fought the player | the species |
| `beat_pokemon` | a foe is knocked out or caught | the species |
| `catch_pokemon` | a Pokémon is caught | the species, and the objective's `conditions` |
| `obtain_egg` | an egg is taken in, in the party or a box | the species |

Any other kind (`speak_to`, `beat_npc`, `custom`…) is yours: `complete(id, index)`, `add(id, index, amount)`, or `record(kind, target, amount)` to count toward every active quest at once.

## The quests in code

| Call | Does |
|---|---|
| `start(id)` | starts a known quest that is neither active nor finished; a failed one starts again from nothing |
| `complete(id, index)` / `add(id, index, amount)` | objective `index` done / counted toward |
| `record(kind, target, amount)` | counts toward every active quest's revealed objectives that match |
| `reveal(id, index)` | a hidden objective counts from now on |
| `fail(id)` | fails an active quest |
| `forget(id)` | as never started |
| `claim(id)` | gives the earnings once; nothing is given while one would not fit (a full bag, a full party) |
| `is_active`, `is_finished`, `is_failed`, `is_claimed`, `progress`, `is_done`, `is_revealed` | what the game asks |
| `in_state(state)` | the quests `ACTIVE`, `FINISHED` or `FAILED`, in the order they came to it (started, finished, failed); kept in the save |
| `register(quest)`, `add_source(callable)`, `ids()`, `quest(id)` | quests made in code, every quest known |
| `add_earning(kind, giver, check)` | a kind of earning of your own |

Signals `started`, `objective_done`, `finished`, `failed`, `forgotten`: what changes, for your own screens. The hook `quest_match` filters what a recorded target matches (see [Hook into the engine](Hook-into-the-engine)).

`WgQuestsService.pokemon_meets(pokemon, conditions)` says whether a Pokémon meets an objective's `conditions`.

## The quest book

The screen `quests` (a `WgQuestBookScreen`) shows the player's quests in four categories: main, side, finished, failed. Open it with `Wildgrass.screens.open(&"quests")`; in a Studio project, a script's `quest_book` opens it.

| Key | Folded | Unfolded |
|---|---|---|
| left, right | the previous or next category, never round | the earnings' previous or next page, round, past four |
| up, down | the list moves under the quest chosen, always first | the goals' lines move, four in view |
| confirm | unfolds the quest chosen | — |
| view key (`view_action`, Tab) | — | turns the part shown: description, earnings, goals |
| cancel | closes, with the `cancel` sound | folds |

With the mouse, folded, the pointer over a quest chooses it and a click unfolds it; a click on a category's arrow shows that category. The wheel is up and down, the right button cancel. Studio's look jumps its list to a quest further than the next at once, without sliding.

No other key makes a sound. The first goal still to do shows under every part; a goal done is marked `✓`.

Each goal says its line: its own `text` if it has one (a text or a key), else its kind's, `wg.quests.goal.<kind>`, with `{name}`, `{amount}` and `{found}`. A `speak_to` or `beat_npc` goal says its `name` (the character's), else its target. For a kind of your own, give the key `wg.quests.goal.<your kind>` in your translations.

```gdscript
var goal := WgQuestObjective.new()
goal.kind = &"speak_to"
goal.target = "elder"
goal.name = "the Elder"   # "Speak to the Elder"
```

The earnings show their icon, name and count: money (`wg.quests.money`, the screen's `money_icon`), an item, a Pokémon or an egg. To draw the book your way, extend it (`_make_card()`, `_show_category()`, `_show_list()`, `_show_unfolded()`, `_show_view()`) and see [Replace a screen](Replace-a-screen).

To draw the book as Studio does, point *wildgrass/screens/quests* to `res://addons/wildgrass/studio/look/studio_quest_book_screen.tscn` ([Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).

## The banner

The banner is the screen `quest_banner` (a `WgQuestBanner`). It waits for the map to show (no battle, menu or transition over it); `Wildgrass.quests.check_up()` shows what waits at once. Back to the title, what waited is forgotten. To draw it your way, see [Replace a screen](Replace-a-screen).

Its look, `res://config/quest_banner.json`:

| Field | Default | Meaning |
|---|---|---|
| `style` | `"lines"` | `lines`: a line per quest sliding in from the left, as below; `window`: a window per quest, its words then its name, sliding down at the top (below the place's banner while it shows), staying 2 s and sliding back up, one after another |
| `background` | `""` | the picture behind each line; empty: a panel of the theme |
| `colors` | `{}` | the words' colour by state (`started`, `finished`, `failed`), `"#rrggbb"`; white if none |
| `shadows` | `{}` | their shadow by state, a pixel down and right; none if none |
| `name_color`, `name_shadow` | `"#ffffff"`, `""` | the quest's name's colour and shadow |
| `font`, `font_size` | `""`, `0` | a font resource or a `.ttf`, `.otf`, `.woff` file, and its size; empty or 0: the theme's |
| `pixel_font` | `false` | the font drawn as pixels, scaled by whole steps |
| `sound` | `"quest_progression"` | the sound role played as the first line shows, or as each window does |
| `top`, `spacing`, `gap` | `34`, `24`, `4` | the first line's height, the distance to each next one, the gap between the words and the name, in pixels |
| `text_top` | `3` | the words' distance from the top of their line |

```json
{ "background": "res://graphics/interface/quest_bg.png", "colors": { "started": "#6ddc20", "finished": "#dc6d6d" }, "name_color": "#101821" }
```

A window's words are `wg.quests.window_started`, `wg.quests.window_finished` and `wg.quests.window_failed` (*New quest*, *Quest completed*, *Quest failed*); a line's, `wg.quests.started`, `finished`, `failed`. The engine's window is a panel of the theme; a banner of yours draws its own in `_make_window(look, words, quest_name, state)`, returning a `Control` of its size, which the banner places and moves. Its exports under *Window style* set where it stops (`window_top`, `window_gap` below the place's banner), its margins, rows and least width.

## Check it

In a debug build, the pause menu's **Debug → Quests** page lists every quest: start it over, complete its next objective, or finish it at once (see [Add a debug option](Add-a-debug-option)).

## See also

- [Set story flags](Set-story-flags): the conditions a quest's state goes into.
- [Give or take an item](Give-or-take-an-item): what counts toward `obtain_item`.
- [Studio: import a project](Studio-Import-a-project): a Studio project's quests are read as they are.
