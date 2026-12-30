This page covers the items kept at the PC: the `pc` config, moving items between the bag and the PC, the items a new game starts with, and `Wildgrass.pc` in code.

> **Example:** the player's room has a PC with a Potion in it, left there by their mother. Later, their bag full of Repels, they leave fifty at the PC and take them back before the desert.

## Principle

`Wildgrass.pc` (a `WgPcService`) holds items besides the bag. It is **off by default** (`item_storage`); what is already stored stays, saved with the game, if you turn it off again. The PC's box screen does not show the items: your game moves them with the calls below.

- **A move is all or nothing:** `deposit()` and `withdraw()` answer false and move nothing if the count is not held or does not fit on the other side.
- **Taking an item out is not receiving it:** no jingle, no `given` signal, and no quest counts it again.
- **Key items** (a pocket that `reveal`s, see [Set up the bag](Set-up-the-bag)) are neither stored nor tossed. An item that is not `consumed` is never tossed, and is stored once unless it `stacks`, as in the bag.
- **A locked bag** (the story flag `bag_locked`) neither stores nor takes out.
- An item registered on a key or as a favourite stays registered while it is at the PC.
- An item your game no longer has is kept in the saved game, not listed, and takes no place.
- The protagonists share the PC's items, as its boxes (see [Switch protagonists](Switch-protagonists)).

## Where things go

| What | Where | Format |
|---|---|---|
| The storage, its limits, a new game's items | `res://config/pc.json` or `.tres` | `WgPcConfig` |

## Steps

1. **Turn it on** in `res://config/pc.json`, with what a new game's PC holds:

   ```json
   {
   	"item_storage": true,
   	"starting_items": {"potion": 1}
   }
   ```

   A starting item that is unknown, a key item or past the limits is left out, with a warning in the log. A game already saved gets none.
2. **Move items** from your own code:

   ```gdscript
   var most := Wildgrass.pc.most_deposited(&"repel")   # what the bag holds, no more than the PC takes
   if most > 0:
   	Wildgrass.pc.deposit(&"repel", most)
   if not Wildgrass.pc.withdraw(&"repel", 10):
   	print("not ten stored, or no room in the bag")
   ```
3. **Leave a present at the PC** from an event's script (see [Write an event script](Write-an-event-script)): `store_item(&"rare_candy", 2)`; false if the PC cannot take them.
4. **Test what is stored** in any condition (see [Set story flags](Set-story-flags)): `stored:potion`, at least one; `stored:potion*3`, at least three. `has:potion` reads the bag alone.
5. **Give each protagonist their own**, if you want it, as the engine is ready:

   ```gdscript
   var pc := Wildgrass.pc
   Wildgrass.protagonists.add_part(&"pc", pc.state, pc.restore, pc.reset)
   ```

## The `pc` config

| Field | Meaning | Default |
|---|---|---|
| `item_storage` | the game keeps items at the PC; off, a new game puts none there | `false` |
| `max_items` | the most different items; 0: no limit | `0` |
| `max_count` | the most of one item; 0: no limit | `999` |
| `starting_items` | what a new game's PC holds: item id → count | `{}` |

A limit lowered later cuts nothing already stored: it only refuses more.

## The PC's items in code

| Call on `Wildgrass.pc` | Does |
|---|---|
| `deposit(id, count)` | from the bag to the PC, all or nothing |
| `withdraw(id, count)` | from the PC to the bag, all or nothing |
| `toss(id, count)` | throws items stored away, all or nothing; false for one that may not be |
| `add(id, count)` | puts items in the PC, not taken from the bag, all or nothing |
| `most_deposited(id)`, `most_withdrawn(id)` | how many may move now; 0 while the bag is locked |
| `room(id)` | how many more the PC takes |
| `can_toss(id)` | whether an item may be tossed |
| `count(id)`, `has(id, at_least)` | how many are stored |
| `stored()`, `items(pocket)` | the ids stored, all or those of a pocket, in the order stored |
| `state()`, `restore(state)`, `reset()` | everything stored, for a part of your own |
| `config()` | the `WgPcConfig` |

Signal `changed(id, count)`: the count of an item stored changed.

## Check it

Turn the storage on with a starting Potion and start a new game: `Wildgrass.pc.count(&"potion")` is 1. Withdraw it: the bag has it, without its jingle. Save, load: it is still in the bag, and the PC is empty.

## See also

- [Give or take an item](Give-or-take-an-item): the bag in code.
- [Use the PC](Use-the-PC): the PC's box screen.
- [Save the game](Save-the-game): the `pc` part, written once an item is stored.
