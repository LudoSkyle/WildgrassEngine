This page covers the party screen (`WgPartyScreen`, its places `WgPartyPlace`, its modes, choosing Pokémon in a script) and a Pokémon's summary (`WgSummaryScreen`, its pages, the `summary` config).

> **Example:** before the tower's challenge, a guard asks the player to enter three Pokémon, Mewtwo not allowed. The party screen opens, the player picks three in order, looks at one's summary on the way, and confirms; the game gets the team.

## Principle

The party screen (`party`) shows a place per Pokémon of the party, two columns, the right one lower. It opens in a **mode**, which says what confirm offers:

| Mode | Opened by | Confirm offers |
|---|---|---|
| `menu` | the pause menu's **Pokémon** entry (shown while `party:any` holds) | its moves with a map use or a use of the engine's, Summary, Move, Give, Take |
| `choose` | `Wildgrass.party.choose()` | Select, Summary, Cancel |
| `team` | `Wildgrass.party.choose({"mode": &"team", …})` | Enter or Withdraw, Summary, Confirm, Cancel |
| `fuse`, `separate` | `Wildgrass.party.choose({"mode": &"fuse", …})` | no question: confirm picks the Pokémon at once |
| `give` | the bag's Give | Give, Summary, Cancel |
| `use` | an item used from the bag (`Wildgrass.party.use_item(id)`) | Use, Summary, Cancel; each place says Able or Unable |
| `battle`, `battle_item` | a battle | Switch; an item used on a Pokémon; the battle's own Pokémon shown (`fighting`: its team, its level cap's copies), not the party's |

- Up and down go a column, left and right a place, round the party; cancel goes back a step, then closes.
- The screen follows the party while open: a Pokémon added, moved or gone shows at once.
- The summary (`summary`) opens from Summary, on that Pokémon; up and down go to the party's previous and next one (its cry plays); left and right turn the pages: Memo, Stats, Moves, then Contest and Ribbons if the `summary` config shows them (never in a battle). An egg stays on Memo.
- Both are replaceable scenes: inherit them, or set *wildgrass/screens/party* and *wildgrass/screens/summary* to your own (see [Replace a screen](Replace-a-screen)).

## Where things go

| What | Where | Format |
|---|---|---|
| The party screen | *wildgrass/screens/party* | default `res://addons/wildgrass/party/party_screen.tscn` (`WgPartyScreen`) |
| A place of it | the screen's `place_scene` | default `res://addons/wildgrass/party/party_place.tscn` (`WgPartyPlace`) |
| The summary | *wildgrass/screens/summary* | default `res://addons/wildgrass/party/summary_screen.tscn` (`WgSummaryScreen`) |
| The party screen's keys, held items' pockets | `res://config/party.json` | `actions`, `hold_pockets` (see [Give the player a Pokémon](Give-the-player-a-Pokemon)) |
| What the summary shows | `res://config/summary.json` or `.tres` | `WgSummaryConfig` |
| Their words | your translations | `wg.party.*`, `wg.summary.*`, `wg.status.*` |

## Steps

1. **Give the party screen its extra keys**, if you want them: two actions of your input map that start moving a Pokémon or its held item, in `res://config/party.json`:

   ```json
   { "actions": { "move": "party_move", "move_item": "party_move_item" } }
   ```

2. **Choose a Pokémon in a script.** The index chosen comes back, -1 if cancelled; the story value `party_chosen` (the config's `chosen_value`) gets it too, for event conditions.

   ```gdscript
   var index := await Wildgrass.party.choose()
   # A tutor: each place says who can learn the move (`anyone`: any can).
   var pupil := await Wildgrass.party.choose({"move": &"cut", "anyone": false})
   if index >= 0:
   	var chosen := Wildgrass.party.at(index)
   ```

3. **Choose a team**: `count` from 1 to 6, `excluded` species that may not enter. Confirm (or the `move` key) validates a full team.

   ```gdscript
   await Wildgrass.party.choose({"mode": &"team", "count": 3, "excluded": [&"mewtwo"]})
   var team := Wildgrass.party.chosen_team()    # in the order entered; [] if cancelled
   ```

   Add `"leave": false` to either to keep cancel from closing the screen.

   **From other Pokémon than the party's** (a box's, three offered by a professor): `pokemon`, 1 to 6 of them. The index is among those given, the party is not touched. It works with `choose`, `team`, and `use` or `give` with an `item` (`use` leaves the item in the bag: take it out yourself); the modes that change the party (`menu`, `fuse`, `separate`) refuse it, logged.

   ```gdscript
   var offered: Array[WgPokemon] = [Wildgrass.pokemon.make(&"eevee", 5), Wildgrass.pokemon.make(&"ralts", 5)]
   var picked := await Wildgrass.party.choose({"pokemon": offered})
   if picked >= 0:
   	Wildgrass.party.add(offered[picked])
   ```

   **Fuse or separate**, as Kyurem with Zekrom or Reshiram: the player picks a Pokémon of species `base`, then one of the `partners` species, which leaves the party and gives the first its form (`fusion_forms` of `Wildgrass.pokemon`: Kyurem, Necrozma and Calyrex, as the reference). `separate` puts it back at the party's end, the first back to form 0, while the party has room. Fused, Kyurem's Scary Face and Glaciate become Fusion Bolt and Freeze Shock (with Zekrom) or Fusion Flare and Ice Burn (with Reshiram), and come back as it is separated, as the main games (`fusion_moves`); better than the reference, whose Kyurem keeps its moves. Both answer -1; the save keeps the Pokémon fused in (`fusion`).

   ```gdscript
   await Wildgrass.party.choose({"mode": &"fuse", "base": &"kyurem", "partners": [&"zekrom", &"reshiram"]})
   await Wildgrass.party.choose({"mode": &"separate", "base": &"kyurem"})
   # Or at once, no screen: Wildgrass.party.fuse(kyurem, zekrom), Wildgrass.party.separate(kyurem)
   ```
4. **Show the contest and ribbons pages**, if your game has them, in `res://config/summary.json`:

   ```json
   { "contest_page": true, "ribbons_page": true }
   ```

5. **Open a summary yourself**, e.g. from your own PC screen:

   ```gdscript
   var shown := Wildgrass.party.at(0)
   Wildgrass.screens.open(&"summary", {"pokemon": shown, "list": Wildgrass.party.all()})
   ```

## From the pause menu

| Choice | Shown | Does |
|---|---|---|
| a move with a map use | not an egg, the move's `map_use` above 0, or a use of the engine's (below) | closes the screen and the menu, sets `chosen_value`, runs that common event (see [Add a move](Add-a-move)); a use of the engine's wins |
| Summary | a `summary` screen is set | opens it |
| Move | two Pokémon or more | the next Pokémon confirmed swaps with it |
| Give | not an egg | opens the bag on the items it can hold (`WgItem.holdable`), in the pockets of `hold_pockets`; the one held goes back to the bag |
| Take | not an egg, holding an item | puts it back in the bag |

**Moves the engine uses itself.** Some moves need no common event: the `party` config's `field_moves` names each one's built-in use, and the party screen offers the move whatever its `map_use`, the use winning over it (`WgFieldMoves`, `Wildgrass.party.field_moves`):

| Use | Moves by default | Does |
|---|---|---|
| `share_hp` | `milk_drink`, `soft_boiled` | asks "Choose a Pokémon." on the screen; another one alive and hurt gets a fifth of the user's HP, the user losing it; refused when the user would give its last HP |
| `sweet_scent` | `sweet_scent` | closes the screen and the menu; with no weather, a wild Pokémon of the ground the player stands on comes out (`wg.field_moves.nothing_here` where none lives, `wg.field_moves.scent_faded` under a weather) |
| `fly` | `fly` | refused unless the `map` config's `fly_flag` is on (where it names one), else unless the map shown is `outside` and `warp_out`; closes, opens the world map in mode `fly` ([Name places](Name-places)); a zone chosen, ends a surf and a hold (`ride.take_off()`, [Surf and ride a bike](Surf-and-ride-a-bike)), shows the field move bar and takes the player to its `fly_point`, facing down, or runs the `map` config's `fly_event` with the point's map number, x and y in its three `fly_values` ([Add a map](Add-a-map)); cancelled, nothing |
| `defog` | `defog` | offered always, refused unless the weather shown is in `defog_weathers` (`fog`); closes, shows the field move bar, says `wg.battle.used`, and the weather shows `none` until the player leaves the map |

A use refused says "It won't have any effect." and the screen stays. A use on the map runs once the screens are shut, the player held as by a common event (`Wildgrass.events.commons.start_call(callable)`, through `WgEventCall`). Give a move a use of your own, which wins over the config's:

```gdscript
Wildgrass.party.field_moves.add(&"headbutt", func(pokemon: WgPokemon) -> void:
	await Wildgrass.dialogue.say("my_game.headbutt"))           # on the map
Wildgrass.party.field_moves.add(&"heal_bell", my_heal_bell, false)  # on the screen: callable(screen, pokemon)
```

**Add a choice of yours** with `Wildgrass.party.add_choice(id, text, callable, condition, before, test)`, the way the pause menu takes entries ([Add a menu entry](Add-a-menu-entry)): `text` a text key; `callable(pokemon)` awaited once taken; shown while the story `condition` holds and `test(pokemon)`, if given, is true; before the engine's choice `before` (`&"summary"`, `&"move"`, `&"give"`, `&"take"`), else last. `remove_choice(id)` takes it back.

```gdscript
Wildgrass.party.add_choice(
	&"follow", "my_game.follow", func(pokemon: WgPokemon) -> void: Wildgrass.followers.chosen = pokemon,
	"lets_go", &"give", func(pokemon: WgPokemon) -> bool: return not pokemon.is_egg()
)
```

## The summary's pages

| Page | Shows |
|---|---|
| Memo | species name, its number in the Pokédex shown, level, types, original trainer and id, experience and to the next level, held item; where, when and at what level it was caught, and, hatched from an egg, when and where the egg was received or found; an egg: how and where it was got (a very mysterious one from 10240 steps to hatch), then how close it is to hatching |
| Stats | nature, HP and the five stats (the one its nature raises ▲ in `raised_color`, the one it lowers ▼ in `lowered_color`), EVs and IVs, ability and its description |
| Moves | the four moves, type, PP; the one under the cursor's category, power, accuracy and description. Confirm picks a move, confirm on another swaps them; picking, the mouse moves the cursor on a move and a click confirms there |
| Contest | each move's condition; the Pokémon's conditions and sheen; a move's appeal and jam while picking |
| Ribbons | its ribbons, twelve a view; confirm picks one, confirm again makes it its title (see [Add a ribbon](Add-a-ribbon)) |

The `summary` config:

| Field | Meaning | Default |
|---|---|---|
| `gender_in_name` | species whose name says their gender: no sign shown | `["nidoranf", "nidoranm"]` |
| `raised_color`, `lowered_color` | the stat a nature raises, lowers (JSON: `"#f27366"`) | red, blue |
| `contest_page`, `ribbons_page` | show those pages | `false` |
| `max_condition` | the highest contest condition | `255` |

The summary's arguments: `pokemon`; `list`, the Pokémon up and down go through (`[pokemon]`); `battle` (`false`); and to choose a move for an item, `choose_move` (the question), `move_can` (`func(index) -> bool`), `refused` (what a move it can't help says), `moves`; it then closes with `chosen_move` (-1: none).

## Draw them your way

On the party screen (a scene inheriting `party_screen.tscn`):

- `place_scene` and `positions`: your place scene (its root a `WgPartyPlace`) and where each of the six stands;
- `_made(place)`: called for each place once made;
- `_choose(text, choices, values, cancel)`: every question it asks; return the index taken.

A `WgPartyPlace` shows a Pokémon's icon (its drawings played faster the more HP it has), name, gender, level, HP bar and `hp/max`, status, and a mark when it holds an item; `colors` (`normal`, `fainted`, `egg`, each with `_picked`) and `bar_colors` (under a third, under two thirds, above) set its look; `show_note(note, kind)` writes Able, Unable, a rank… (`note_kind`: `able`, `unable`, `learned`, `rank`, `banned`, `none`).

On the summary (a scene inheriting `summary_screen.tscn`): override `_show_pokemon()`, `_show_page()` and `_show_keys()`, and read what to show from `memo()`, `dex_number()`, `to_next_level()`, `level_progress()`, `pages`, `page_shown`, `neighbour_page(step)`, `can_select()`, `picking`, `move_cursor`, `move_held`, `picking_ribbon`, `ribbon_cursor`, `picked_ribbon()`, `title_line(ribbon)`.

### Add a page to the summary

A page of yours is an id added to `pages`: left and right then reach it. Inherit the summary's scene (*New Inherited Scene*), add a `Label` named `Notes` where the page is to be written, and extend the script:

```gdscript
# res://screens/my_summary.gd
extends WgSummaryScreen

const NOTES := &"notes"


func _show_pokemon() -> void:
	texts_used["page_notes"] = "my_game.notes"    # its name, on the pages beside it
	if not battle and not choosing_move and not NOTES in pages:
		pages.append(NOTES)
	super._show_pokemon()


func _show_page() -> void:
	var notes := $Notes as Label
	notes.visible = page_shown == NOTES
	notes.text = "Friendship: %d" % pokemon.friendship
	notes.move_to_front()
	super._show_page()
```

Point *wildgrass/screens/summary* to your scene, and give `my_game.notes` its words. An egg stays on Memo.

Over Studio's summary, inherit `res://addons/wildgrass/studio/look/studio_summary_screen.tscn` and extend `WgStudioSummaryScreen`. Its key buttons take a page's name from `_page_word()`, not from `texts_used`:

```gdscript
func _page_word(id: StringName) -> String:
	return "my_game.notes" if id == NOTES else super._page_word(id)
```

### Change the words

Every word on both is an export holding a key (`selected_text`, `level_text`…): change it in the Inspector, or give the key your words (see [Translate your game](Translate-your-game)).

## See also

- [Give the player a Pokémon](Give-the-player-a-Pokemon): the party and its config.
- [Make an item usable](Make-an-item-usable): items used on a Pokémon from the bag.
- [Set up the bag](Set-up-the-bag): the bag the Give choice opens.
- [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio): Studio's look for both screens.
