This page covers the bag's pockets and limits, the bag screen (its modes, keys, sorting, search, registered items) and the shortcuts screen that uses registered items from the map.

> **Example:** the bag has seven pockets, from Items to Favourites. The player registers the Bicycle on the up key; on the map, the shortcuts key shows the four registered items and up rides the bike.

## Principle

The `bag` config lists the pockets in the order shown. Each item names its pocket by id (see [Add an item](Add-an-item)); the bag screen shows every pocket of the config, an empty one too, each item with its count.

- **A pocket that `reveal`s** (Key Items) shows its item on screen when a message gives it, and plays the `key_item` jingle instead of `item`.
- **A pocket that is `registered`** (Favourites) lists the items registered, whatever their pocket, instead of its own.
- **A pocket that is `numbered`** (TMs, Berries) keeps the games' order when sorted by number: items at one `position` go by their number (`data.number`, a Studio item's own; those without come last), then by id with its numbers counted (`tm99` before `tm100`). In another pocket they keep the order received.
- **Registered items:** an item `usable` outside battle can be put on one of four keys (up, left, down, right) or kept as a favourite. The shortcuts screen uses the keys' items from the map.
- The bag screen opens where it was left in each mode (the pocket and the line), saved with the game.
- While the story flag `bag_locked` is on, the pause menu hides the Bag entry and the shortcuts screen does not open.

## Where things go

| What | Where | Format |
|---|---|---|
| The pockets and limits | `res://config/bag.json` or `.tres` | `WgBagConfig` |
| The pockets' names | your translations | keys `wg.pocket.items`, `wg.pocket.medicine`, `wg.pocket.balls`, `wg.pocket.tms`, `wg.pocket.berries`, `wg.pocket.key_items`, `wg.pocket.favourites` |
| The bag screen | screen `bag` | `WgBagScreen`, `res://addons/wildgrass/bag/bag_screen.tscn` |
| The shortcuts screen | screen `shortcuts` | `WgShortcutsScreen`, `res://addons/wildgrass/bag/shortcuts_screen.tscn` |
| The screens' words | your translations | keys `wg.bag.*` and `wg.cancel` (see the screen's fields below) |
| The key that opens the shortcuts | `res://config/movement.json` | `actions.shortcuts` (`ui_focus_prev`) |

## Steps

1. **List the pockets.** Write `res://config/bag.json`; leave out a key to keep its default:

   ```json
   {
       "pockets": [
           {"id": "items", "name": "wg.pocket.items"},
           {"id": "medicine", "name": "wg.pocket.medicine"},
           {"id": "balls", "name": "wg.pocket.balls"},
           {"id": "tms", "name": "wg.pocket.tms", "numbered": true},
           {"id": "berries", "name": "wg.pocket.berries", "numbered": true},
           {"id": "key_items", "name": "wg.pocket.key_items", "reveal": true},
           {"id": "favourites", "name": "wg.pocket.favourites", "registered": true}
       ],
       "battle_pockets": ["items", "medicine", "balls", "berries"],
       "max_count": 99,
       "max_money": 999999,
       "info": "wide"
   }
   ```

   These pockets are the engine's default list (`battle_pockets` is empty by default). Rename, reorder, or remove pockets; a pocket needs an `id`, its `name` is a text key.
2. **Fill them.** Set each item's `pocket` to one of the ids; `position` orders a pocket sorted by number.
3. **Open it.** The pause menu's Bag entry opens it. From code:

   ```gdscript
   Wildgrass.screens.open(&"bag")
   ```

4. **Register an item.** In the bag, choose an item that is `usable`, then *Register*, then a key or *Favourite*. On the map, the shortcuts key (`actions.shortcuts` of the `movement` config) opens the shortcuts screen; a direction uses the item on that key; cancel or the same key closes it. A click on a key's row uses its item and the right button closes the screen. The wheel uses nothing.
5. **Let the player pick an item for the game.** Open the bag in a mode that chooses, and read `result` once it closes:

   ```gdscript
   var shown := Wildgrass.screens.open(&"bag", {"mode": &"plant", "pockets": [&"berries"]}) as WgBagScreen
   if shown != null and not shown.is_closed():
       await shown.closed
   if shown != null and not shown.result.is_empty():
       print("chosen: ", shown.result)
   ```

   A pocket asked that the config lacks is logged; with no pocket left to show, the screen closes at once.
6. **Lock the bag** during a scene: `Wildgrass.story.set_flag(&"bag_locked")`; `Wildgrass.story.clear_flag(&"bag_locked")` opens it again.

## The `bag` config

| Field | Default | Meaning |
|---|---|---|
| `pockets` | the seven above | `{"id", "name", "reveal", "registered", "numbered"}` each, in the order shown |
| `battle_pockets` | `[]` | the pockets shown in a battle, in order; empty: all but the `registered` one |
| `sell_pockets` | `[]` | the pockets shown to sell in a shop, in order; empty: all but the `registered` one and those that `reveal` (the key items) |
| `max_count` | `99` | the most of one item; `0`: no limit |
| `max_money` | `999999` | the most money |
| `reveal_seconds` | `1.0` | how long a revealed item stays once its message is written |
| `remember_place` | `true` | the screen opens where it was left in its mode; `false`: first pocket, top line |
| `register` | `true` | offers Register, the `registered` pocket, the *Favourites first* sort, and the shortcuts screen; `false`: none of them |
| `info` | `"wide"` | how the item under the cursor shows at first: `wide` (its description too) or `compact` |
| `actions` | `{"sort": "ui_focus_prev", "info": "ui_focus_next"}` | the input actions of the screen's own keys; `""`: the key does nothing |

## The bag screen

On an item, confirm asks in the message box, in this order: **Use** (it can be used now), **Give** (`holdable`, and a Pokémon not an egg in the party: the party screen opens to choose who holds it), **Register** or **Unregister**, **Toss** (a `consumed` item: how many, then yes or no), **Cancel**. The list ends with a Cancel line that closes the bag. Left and right turn the pockets; up and down move round the list.

**Add a choice of yours** with `Wildgrass.bag.add_choice(id, text, callable, condition, before, test)`, as on the party screen ([Show the party and summary](Show-the-party-and-summary)): `text` a text key; `callable(item)` awaited once taken, given the `WgItem`; shown while the story `condition` holds and `test(item)`, if given, is true; before the engine's choice `before` (`&"use"`, `&"give"`, `&"register"`, `&"unregister"`, `&"toss"`), else after them, before Cancel. It shows in the `menu` mode only, in the engine's bag and in Studio's. The bag stays open and follows the items your callable gives or takes; it closes if the callable starts a common event, for the map to run it. `remove_choice(id)` takes the choice back, `choices(item)` lists those shown on an item.

```gdscript
Wildgrass.bag.add_choice(
	&"examine", "my_game.examine",
	func(item: WgItem) -> void: await Wildgrass.dialogue.say(item.description),
	"", &"toss", func(item: WgItem) -> bool: return not item.description.is_empty()
)
```

- **The `sort` key** asks *By Name*, *By Number*, *Favourites first* (with `register`) or *Search*. A sort is kept in the bag's order and saved. *Search* lists the items whose names hold the letters typed (25 at most); a letter that would leave nothing found counts as any letter.
- **The `info` key** turns `wide` into `compact` and back; the bag keeps the choice, saved.

The arguments of `Wildgrass.screens.open(&"bag", args)`:

| Argument | Meaning |
|---|---|
| `mode` | `menu` (the default): every choice above; `hold`: confirm on a `holdable` item closes with it; `plant`: confirm on a berry (`data.berry`) closes with it; `battle`: the `battle_pockets`, only `battle_usable` items; `sell`: the `sell_pockets`, each item's selling price shown, confirm sells it, in the `currency` given if any (see [Open a shop](Open-a-shop)); `deposit`, `withdraw`, `toss_stored`: an item stored at the PC, taken out, tossed (see [Store items at the PC](Store-items-at-the-PC)) |
| `pocket` | the pocket shown first; else where the mode was left, else the first |
| `pockets` | the ids of the pockets shown, in order; empty: all |
| `refusal` | in the `battle` mode, `func(id: StringName) -> String`: a text key saying why not, or `""` |

In the `hold` and `plant` modes, another item plays the `buzzer` sound; in the `battle` mode, a refused one has its key said and the bag stays open. Cancel closes with an empty `result`. After a Use that starts a common event, the screen closes back to the map (`left_for_map` is true).

The scene's nodes and words are fields of `WgBagScreen`, set in the Inspector of your own scene:

| Group | Fields |
|---|---|
| Nodes | `pocket_name` (`Label`), `list` (`Tree`: names, then counts), `scroll_bar`, `icon` (`TextureRect`), `description` (`Label`), `details`, `search` (`Label`), `count_width` (40), `shown_rows` (4) |
| Texts | `selected_text`, `use_choice`, `give_choice`, `toss_choice`, `register_choice`, `unregister_choice`, `cancel_choice`, `cancel_line`, `toss_count_text`, `toss_confirm_text`, `sort_text`, `by_name_choice`, `by_number_choice`, `sorted_by_name_text`, `sorted_by_number_text`, `favourites_first_choice`, `search_choice`, `searching_text`, `register_text`, `up_choice`, `left_choice`, `down_choice`, `right_choice`, `favourite_choice` |

Each text field holds its key by default: `selected_text` is `wg.bag.selected`, `use_choice` is `wg.bag.use`, and so on; the cancels are `wg.cancel`.

## The shortcuts screen

`WgShortcutsScreen` shows four rows, `Up`, `Left`, `Down`, `Right`, under its `rows` node (`Panel/Rows`); each row holds a `Label` `Key`, a `TextureRect` `Icon`, a `Label` `Name`, a `Label` `Count`. Its words: `up_text`, `left_text`, `down_text`, `right_text` (`wg.bag.on_up`…) and `empty_text` (`wg.bag.no_item`). A key with no item, or one that cannot be used, plays the `buzzer` sound. `Wildgrass.menu.open_shortcuts(args)` opens it as the key does (not while a screen is open, the bag is locked, or `register` is off); `close_action` is the input action that closes it too.

To draw either screen your way, see [Replace a screen](Replace-a-screen).

## Registration and order in code

| Call on `Wildgrass.bag` | Does |
|---|---|
| `register(id, key)` | puts `id` on `up`, `left`, `down` or `right`; no key: a favourite. The item that had the key becomes a favourite |
| `unregister(id)`, `is_registered(id)` | |
| `on_key(key)`, `key_of(id)`, `registered()` | the item on a key, the key of an item, every item registered (the keys', then the favourites) |
| `sort(pocket, by, backwards := false)` | `backwards`: the other way round, by number or by name; `by`: `number` (positions; at one position, the order received, or in a `numbered` pocket the items' numbers then their ids), `name` or `favourites` |
| `held()` | every item held, in the order received or sorted |
| `is_locked()` | true while the story flag `bag_locked` is set: the bag reads empty (`count()` 0, nothing held, in a pocket or found), nothing is taken out, an item given is kept for later, a shop sells nothing; the money is not locked |
| `find(letters, pockets)` | the items held whose names hold `letters` in a row, accents and case aside |
| `place(mode)`, `set_place(mode, pocket, line)` | where the screen was left in a mode |
| `info()`, `set_info(shown)` | `compact` or `wide` |

## See also

- [Add an item](Add-an-item): `pocket`, `position`, `usable`, `holdable`.
- [Make an item usable](Make-an-item-usable): what Use does.
- [Add a menu entry](Add-a-menu-entry): the pause menu and its Bag entry.
- [Change the controls](Change-the-controls): the input actions.
- [Make an item work in battle](Make-an-item-work-in-battle): the bag in a battle.
- [Studio: import a project](Studio-Import-a-project): a Studio project gets Studio's pockets.
