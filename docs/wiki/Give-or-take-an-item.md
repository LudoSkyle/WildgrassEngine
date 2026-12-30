This page covers putting items in the bag and taking them out, items lying on a map, money, and the conditions that test what the player carries.

> **Example:** a scientist hands the player three Potions and takes back his lost Lab Key; on Route 1, a Poké Ball on the grass holds an Antidote; the ferryman lets the player on only with 500 money.

## Principle

`Wildgrass.bag` (a `WgBagService`) counts each item the player holds, in the order received, and the money. It is saved with the game.

- **All or nothing.** Giving three Potions to a full bag gives none and says false; taking five from three takes none.
- An item fits up to the bag config's `max_count` (99; 0: no limit). An item not `consumed` that does not `stack` fits once.
- **Receiving is giving with a voice.** `receive()` adds, then emits `given`: the jingle `item` plays (`key_item` for a pocket that `reveal`s, `tm` for a TM, `berry` for a berry), and a message shown waits for it. `add()` adds silently.
- Every item that enters the bag counts toward quests' `obtain_item` objectives (see [Set up a quest](Set-up-a-quest)).
- Money stays between 0 and the bag config's `max_money` (999999).

## Where things go

| What | Where | Format |
|---|---|---|
| The limits | `res://config/bag.json` | `max_count`, `max_money`, `reveal_seconds` (see [Set up the bag](Set-up-the-bag)) |
| The jingles | `res://config/audio.json` | roles `item`, `key_item`, `tm`, `berry` (see [Play music and sounds](Play-music-and-sounds)) |
| An item on a map | the map scene, under its `Entities` node | a `WgItemBall` node |
| The words of an item ball | your translations | keys `wg.item.found`, `wg.item.no_room` |
| The key item shown | screen `item_reveal` | `WgItemReveal`, `res://addons/wildgrass/bag/item_reveal.tscn` |

## Steps

1. **Give in a message.** A tag in the text gives when the writing reaches it:

   ```text
   Here, take these.[give=potion*3]
   ```

   A message holding `[give=…]` is the game's voice: it shows no speaker. An item of a `reveal` pocket (Key Items) shows on the `item_reveal` screen while the line is written, then `reveal_seconds` (1) more. Refused (the bag full), it is logged and the message goes on.
2. **Show an item without giving it.** `[reveal=lab_key]` shows the item on the `item_reveal` screen as a gift's, the bag unchanged; the line then stays `reveal_seconds` once written. An unknown item is logged. In code: `Wildgrass.bag.reveal(&"lab_key")` during a message.
3. **Take in a message.** `[take=lab_key]` or `[take=potion*2]`. Too few: nothing taken, logged.
4. **Give or take in code**, when the game must know whether it worked:

   ```gdscript
   if not Wildgrass.bag.receive(&"potion", 3):
       await Wildgrass.dialogue.say("The bag is full.")
   Wildgrass.bag.remove(&"lab_key")
   ```

5. **Leave an item on a map.** Open the map scene, add a `WgItemBall` under its `Entities` node, on the cell. In the Inspector set `item` (`antidote`) and `count`. Add a `Sprite2D` child with the ball's picture. Interacted with, the item goes in the bag, `text` is said (`wg.item.found`: `{item}` is the item's name, its plural past one; `{count}` the count), and the ball is gone for good: its local flag `taken` is set, and it is freed each time the map loads. A full bag says `full_text` (`wg.item.no_room`), and the ball stays.
6. **Hide one.** Turn on `invisible`: nothing shows and nothing blocks, but facing the cell and pressing the interact key finds it.
7. **Give or take money.**

   ```gdscript
   Wildgrass.bag.add_money(500)
   if Wildgrass.bag.spend(500):
       Wildgrass.story.set_flag(&"ferry_paid")
   ```

   `spend()` takes nothing and says false when there is not enough; `add_money()` with a negative amount takes, down to 0.
8. **Test what the player carries** in any condition (an event page, `WgShowIf`, a talk's states, a menu entry):
   - `has:potion`: at least one; `has:potion*3`: at least three;
   - `money:500`: at least 500.

## The bag in code

| Call on `Wildgrass.bag` | Does |
|---|---|
| `receive(id, count)` | adds all or nothing, then `given`: its jingle; false if unknown or it does not fit |
| `add(id, count)` | adds all or nothing, silently |
| `can_add(id, count)`, `room(id)` | true if it would fit; how many more fit |
| `take_back(id, count)` | takes out what was just given, from a locked bag too: a gift that could not be given whole |
| `put(id, count)` | adds as `add()`, not counted for quests: items already the player's, coming back |
| `remove(id, count)` | takes all or nothing; false if there are fewer |
| `count(id)`, `has(id, at_least)` | how many are held |
| `items(pocket)` | the ids held in a pocket, in the bag's order |
| `item(id)` | the `WgItem`, as `Wildgrass.items.item()` |
| `money`, `add_money(amount)`, `spend(amount)` | the money |
| `reveal(id)`, `reveals(id)` | shows an item over the message under way; whether its pocket reveals as given |
| `use(id)`, `can_use(id)` | uses an item as the bag's Use does (see [Make an item usable](Make-an-item-usable)) |
| `config()` | the `WgBagConfig` |
| `reset()` | empty bag, no money |

Signals: `changed(id, count)`, `money_changed(money)`, `given(id, count)`, `sorted(pocket)`, `registered_changed`. Draw your own money window or bag icon from them.

Other ways, in their own pages: an event's money command `WgEventChangeMoney` ([Event commands](Event-commands)); a script's `give_item`, `take_item`, `has_item`, `item_count` ([Write an event script](Write-an-event-script)); a quest's `item` and `money` earnings ([Set up a quest](Set-up-a-quest)); the money window of a message ([Show a message](Show-a-message)).

The reveal screen shows the item's icon over the message box and passes the keys to it. To draw it your way, see [Replace a screen](Replace-a-screen): `WgItemReveal` sets its `icon` node (`Panel/Icon`, a `TextureRect`) to the item's icon. Set its `fade_seconds` to fade its `fading` node (the screen, if empty) in and out: closed, it leaves the screens at once and its picture fades out after. Studio's look has its own, in the player's message frame ([Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).

## Check it

In a debug build, the pause menu's **Debug** page has *Fill the bag* and *Empty the bag* (see [Add a debug option](Add-a-debug-option)).

## See also

- [Add an item](Add-an-item): making the items given.
- [Show a message](Show-a-message): every message tag.
- [Set story flags](Set-story-flags): conditions, and the local flag of an item ball.
- [Add a sign](Add-a-sign): `WgInteractable`, which an item ball is.
