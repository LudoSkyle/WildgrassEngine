This page covers items: making one as a resource, every field of `WgItem`, where the engine finds items, and the items service.

> **Example:** the game needs a Potion. It sits in the Medicine pocket, shows its icon and description in the bag, heals 20 HP, and a Pokémon may hold it.

## Principle

An item is a `WgItem` resource, one file per item, named by its id. `Wildgrass.items` (a `WgItemsService`) finds items by id; `Wildgrass.bag` holds what the player carries (see [Give or take an item](Give-or-take-an-item)).

- **The id is everything.** Code, message tags, conditions and saves name an item by its `id`: `potion`.
- An item is looked for, in this order: one registered in code, then `res://items/<id>.tres`, then the sources a game or module adds. The first found wins.
- Every item of the folder is read once while the title shows; an unknown id is logged once and gives `null`.
- **The `kind` decides what using it does.** Items that work alike share one kind (`heal`, `repel`…) and put their numbers in `data` (see [Make an item usable](Make-an-item-usable)).
- `name`, `description` and `plural` are text keys (or plain text): your translations give the words.

## Where things go

| What | Where | Format |
|---|---|---|
| An item | `res://items/<id>.tres` | `WgItem` resource |
| Its icon | anywhere, e.g. `res://graphics/icons/` | PNG; the engine's bag scene shows it in a 32×32 box |
| Its words | your translations | keys of your own, e.g. `item.potion.name`, `item.potion.description`, `item.potion.plural` |
| Its pocket | `res://config/bag.json` | a pocket id (see [Set up the bag](Set-up-the-bag)) |

The folder is the project setting *wildgrass/paths/items*.

## Steps

1. **Create the item.** In the FileSystem dock, right-click `res://items/`, *New Resource…*, choose `WgItem`, save it as `potion.tres`.
2. **Name it.** In the Inspector set `id` to `potion` (the file name, without `.tres`), `name` to `item.potion.name`, `plural` to `item.potion.plural`, `description` to `item.potion.description`.
3. **Place it in the bag.** Set `pocket` to `medicine` and `position` to `1`: its place when the pocket is sorted by number.
4. **Give it a picture.** Drag a PNG on `icon`, or type its path in `icon_path` to load it only when it first shows.
5. **Say how it is used.** Set `kind` to `heal` and `data` to `{"hp": 20}`; turn on `usable` (from the bag), `battle_usable` (in a battle) and `holdable` (a Pokémon may hold it). Leave `consumed` on: a Potion is used up.
6. **Try it.** Give a few to the player from any script:

   ```gdscript
   Wildgrass.bag.receive(&"potion", 3)
   ```

## The fields of `WgItem`

| Field | Default | Meaning |
|---|---|---|
| `id` | `&""` | its name in code; empty: the file name |
| `kind` | `&""` | what using it does, shared by items that work alike |
| `name` | `""` | a text key or text |
| `description` | `""` | shown under the list in the bag |
| `plural` | `""` | the name past one (`name_for(count)` picks); empty: `name` |
| `pocket` | `&""` | the id of its pocket; one the bag config lacks holds it in no pocket shown |
| `position` | `0` | its place when a pocket is sorted by number; items at one position keep the order received, or in a `numbered` pocket go by `data.number`, then by id, numbers counted (`tm99` before `tm100`) |
| `price` | `0` | what it costs; the engine reads nothing from it yet |
| `icon` | none | a `Texture2D` |
| `icon_path` | `""` | its icon's file, loaded the first time it shows; then `icon` is not saved in the resource |
| `consumed` | on | used up when used; off: held once (unless `stacks`), never tossed, shown without a count |
| `stacks` | off | not consumed, yet held as many times as given |
| `usable` | off | the bag offers Use outside battle (and Register) |
| `battle_usable` | off | the bag shows it in a battle |
| `holdable` | off | a Pokémon may hold it: the bag offers Give |
| `data` | `{}` | its kind's numbers: `hp`, `steps`, `berry`…; `number`, its number in the games' list (a Studio item's own), orders a `numbered` pocket |

`max_count` in the bag config (99) caps how many of one item the bag holds. An `icon_path` whose file is missing shows no icon.

## The items in code

| Call on `Wildgrass.items` | Does |
|---|---|
| `item(id)` | the `WgItem`; `null`, logged once, if unknown |
| `has(id)` | true if the item exists (not: if the player holds it) |
| `ids()` | every item id known, none read: registered, the folder's, the sources' |
| `register(item)` | makes an item made in code known; it wins over a file |
| `add_source(source, lister)` | `source(id) -> WgItem` gives items the engine lacks; `lister() -> Array` lists their ids |
| `add_use(id_or_kind, use)`, `add_pokemon_use(id_or_kind, use)` | what using it does (see [Make an item usable](Make-an-item-usable)) |
| `bag_config()` | the `WgBagConfig` |

```gdscript
var bell := WgItem.new()
bell.id = &"bell"
bell.name = "item.bell.name"
bell.pocket = &"key_items"
bell.consumed = false
Wildgrass.items.register(bell)
```

`find(id, report)`, `pending_loads()`, `source_ids()` and `adopt(id, resource)` serve the engine's data loader; a game does not need them.

## Check it

In a debug build, the pause menu's **Debug** page has *Fill the bag* (every item, key items aside) and *Empty the bag* (see [Add a debug option](Add-a-debug-option)).

## See also

- [Give or take an item](Give-or-take-an-item): putting items in the bag.
- [Make an item usable](Make-an-item-usable): every `kind` and its `data`.
- [Set up the bag](Set-up-the-bag): pockets and the bag screen.
- [Make an item work in battle](Make-an-item-work-in-battle): balls and battle uses.
- [Translate your game](Translate-your-game): the words of `name` and `description`.
- [Studio: import a project](Studio-Import-a-project): a Studio project's items are written into `res://items/` with their icons.
