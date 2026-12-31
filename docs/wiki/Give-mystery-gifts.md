This page covers mystery gifts: Pokémon, eggs and items the player receives once: by a code, from a list on the Internet, or from a script.

> **Example:** at a convention you hand out cards with the code `SPRING26`. The player gives it to the deliveryman of any Pokémon Center: a shiny Pikachu and three Rare Candies, once, and the game is saved.

## Principle

`Wildgrass.mystery_gifts` (a `WgMysteryGiftsService`) holds the gifts of your game's files and gives them. **There is none by default:** a game that sets nothing is unchanged, and its saved games too.

- **All or nothing:** a gift is received whole, or not at all. Without room for its items in the bag, or for its Pokémon in the party and the boxes, nothing comes and the gift can be asked for later.
- **Once a game:** a gift received is refused from then on, by its code or its id. A new game may receive it again. Never use an id again for another gift: those who received the first would not get the second.
- **The game is saved** as the gift comes, in its slot, without the `save` sound. Where it cannot be (the story flag `save_disabled`, a battle, a slot holding another game, every slot taken, a disk that is full), the player has the gift all the same: tell them to save (`is_saved` is false).
- **A gift with a mistake is left out**, whole, with a line in the log that says what is wrong; the others are kept.
- The items count for quests, the Pokémon for the Pokédex. No jingle plays for each.
- The protagonists share the gifts received (see [Switch protagonists](Switch-protagonists)).
- **Offline unless you say otherwise:** without an address nor a source of your own, the game never connects.
- **A menu** asks for the code, lists the gifts of the Internet and those received; you choose who opens it (step 3).
- **A code is typed on a keyboard:** with a joypad alone, or on a phone, a player cannot type one yet. Give such a gift another way, by the list on the Internet or a script.

## Where things go

| What | Where | Format |
|---|---|---|
| The gifts, the list's address | `res://config/mystery_gifts.json` or `.tres` | `WgMysteryGiftsConfig` |
| Gifts published later | a JSON file on any web host | the same `gifts` |
| Your own screens | *Project Settings*: *wildgrass/screens/mystery_gift*, `…_online`, `…_received`, `…_opening` | the scene's path |

## Steps

1. **Write the gifts** in `res://config/mystery_gifts.json`:

   ```json
   {
   	"gifts": [
   		{
   			"giftId": "spring26",
   			"title": {"en": "Spring gift", "fr": "Cadeau de printemps"},
   			"code": "what make_code.gd printed",
   			"items": [{"id": "rare_candy", "count": 3}],
   			"creatures": [{"id": "pikachu", "level": 20, "shiny": true}],
   			"eggs": [{"id": "togepi"}]
   		}
   	]
   }
   ```
2. **Make the code's fingerprint**, with the gift's id and the code (1 to 15 plain letters, digits or signs; capitals do not matter), and write what it prints as `code`:

   ```
   godot --headless --path <game> -s res://addons/wildgrass/mystery_gift/make_code.gd -- spring26 SPRING26
   ```

   Never write the code itself: such a gift is left out. A gift without a `code` is one only your scripts give.
3. **Open the menu** from an event, with the command `WgEventMysteryGift`, or from your own code:

   ```gdscript
   await Wildgrass.mystery_gifts.open()
   ```

   The player types a code or looks at the gifts received; with an address or a source, they also choose one on the Internet. Nothing opens it by itself. For a line in the pause menu, see [Add a menu entry](Add-a-menu-entry).
4. **Or give one from a script**, by its id, with a code or not: `Wildgrass.mystery_gifts.receive(&"spring26")`. The same checks, once only.
5. **Test it was received** in any condition (see [Set story flags](Set-story-flags)): `mystery_gift:spring26`.

## The screens

| Screen | Class | Shows |
|---|---|---|
| `mystery_gift` | `WgMysteryGiftScreen` | the menu, and the code being looked for |
| `mystery_gift_online` | `WgMysteryGiftOnlineScreen` | the gifts of the list, six at a time |
| `mystery_gift_received` | `WgMysteryGiftReceivedScreen` | the gifts received, the newest first; confirm opens one on what it held |
| `mystery_gift_opening` | `WgMysteryGiftOpeningScreen` | a gift opening, then what it held, with the `item` jingle |

- A gift received is saved, then opens. Where the game cannot be saved, a message says so after it opened.
- A code refused says why, then asks whether to type one again. An empty code goes back to the menu.
- Cancel gives up while the game looks for a gift.
- What a gift held shows four things a page: its Pokémon, its eggs, its items; left and right, the wheel, or a click or a tap on the page's number ("2/3") turn the pages.
- To show a gift you gave from a script: `Wildgrass.screens.open(&"mystery_gift_opening", {"gift": result.gift})`.

Replace one as any other (see [Replace a screen](Replace-a-screen)). `WgMysteryGiftContents` draws what a gift held in the last two. Their words are the keys `wg.gift.…`, fields of the classes in the Inspector (see [Translate your game](Translate-your-game)); in French, for instance, `wg.gift.title` is "Cadeau Mystère". In a Studio project they take the project's own lines, and [Studio's look](Studio-Draw-screens-as-Studio) its pictures.

## What a gift holds

| Key | Meaning |
|---|---|
| `giftId` | its id: 1 to 64 letters, digits, `_`, `-` or `.`, or a whole number. Of two gifts with one id, the first is kept |
| `title` | 1 to 64 letters, or one for each language, `{"en": "…", "fr": "…"}`: a language missing shows English, else the first |
| `code` | the fingerprint of its code; without it, no code opens it |
| `items` | `{id, count}` each, `count` 1 to 999, 1 by default. Keep it within the `bag` config's `max_count`: a gift of more never fits |
| `creatures` | its Pokémon, level 5 by default |
| `eggs` | its eggs, level 1 by default |

A gift holds 30 lines at most. Its title and its names cannot hold `[`, `]`, `{`, `}` nor a backslash, the signs of the messages' tags. A Pokémon or an egg, `id` alone being required:

| Key | Meaning |
|---|---|
| `id` | its species |
| `level` | 1 to the `pokemon` config's `max_level` |
| `shiny`, `no_shiny` | `true`: always, never; without them, drawn |
| `form` | the number of one of its forms |
| `gender` | 1 male, 2 female; a species of one gender keeps its own |
| `nature` | an id, or its number |
| `given_name` | its nickname, 20 letters at most |
| `captured_with` | its ball, an item |
| `item` | the item it holds; an egg holds none |
| `ability` | an ability's id |
| `loyalty` | its friendship, 0 to 255 |
| `stats` | its individual values, 0 to 31: `[HP, Attack, Defense, Speed, Special Attack, Special Defense]`; `null` leaves one drawn |
| `bonus` | its effort values, in the same order |
| `moves` | four at most; `null` keeps the move its level gives there, `"__remove__"` takes it away |
| `trainer_name`, `trainer_id` | its first trainer; without them, the player |

Anything else is drawn, as for any Pokémon (see [Give the player a Pokémon](Give-the-player-a-Pokemon)). A key that is not in these tables is ignored, with a line in the log.

## What a code hides

The fingerprint does not show the code to whoever opens your game's files. But it hides no more than that: a short or common word can be found by trying many, and **the gift's title and contents can be read**. For a real surprise, publish the gift when the day comes, in a list on the Internet or a later version of the game, or plug a source of your own. The list on the Internet can be read by anyone too.

## Publish gifts on the Internet

1. **Put a JSON file on a web host**, any that serves plain files. It holds gifts in the format above, as an array or as `{"gifts": […]}`:

   ```json
   [
   	{"giftId": "summer26", "title": "Summer gift", "items": [{"id": "potion", "count": 5}]}
   ]
   ```
2. **Set its address** in `res://config/mystery_gifts.json`:

   ```json
   {"url": "https://example.com/gifts.json"}
   ```
3. To publish a gift, add it to the file; to end it, take it out. Players need no new version of the game.

| Key | Meaning | By default |
|---|---|---|
| `url` | the list's address; empty, the game never connects | empty |
| `timeout` | how many seconds the game waits for it, 1 to 60 | 10 |

`online_gifts()` lists its gifts, without those received, those with a `code` and those whose id is one of your files'; `take()` gives one. A gift with a `code` is given by its code only: `receive_code()` looks at your files first, then at the list.

- **When it connects:** only when the list is asked for, or a code your files do not have. The list is read again each time.
- **What is sent:** a plain read of the address. Nothing about the player, their game or their system, nor the code they gave. The host still sees the player's IP address, as for any page: say so in your game's privacy notice if you need one.
- **The address** must be `https://`; `http://` works for `localhost`, `127.0.0.1` and `[::1]` only, to try a list on your computer. A wrong one is logged and the game stays offline.
- **Give the final address:** one that redirects is refused, and so are links that a file-sharing site turns into another.
- **Limits:** 256 KB, and the first 200 gifts. A list too heavy, broken or out of reach is no answer; one gift with a mistake is left out alone.
- **Android:** tick the `INTERNET` permission in the export preset, or no list is ever reached.
- **Web:** the browser reads the list only if its host allows your game's site (the `Access-Control-Allow-Origin` header), and sends its own `User-Agent`.

## A source of your own

Extend `WgMysteryGiftSource` to get gifts from elsewhere, a server of yours for instance; the engine provides none. It takes the place of the `url`. Its methods may be coroutines. The engine checks what they answer as it checks your files, looks at your files first, and gives, counts and saves the gifts itself.

```gdscript
extends WgMysteryGiftSource

## Every gift to choose from; null if there is no answer.
func list_gifts() -> Variant:
	return await my_server.gifts()

## The gift of that code, in capitals; {} if none; null if there is no answer.
func find_by_code(code: String) -> Variant:
	return await my_server.gift_of(code)

## The player gave up: stop asking.
func cancel() -> void:
	my_server.stop()
```

Set it as the engine is ready: `Wildgrass.mystery_gifts.source = preload("res://my_source.gd").new()`. `online_gifts()` and `receive_code()` then ask it. A question given up, or asked in a game the player has left, gives nothing even if its answer comes later.

## In code

| Call on `Wildgrass.mystery_gifts` | Does |
|---|---|
| `open()` | opens the menu: await it, it ends when the player leaves |
| `receive_code(code)` | gives the gift a code opens: await it |
| `receive(id)` | gives one of your files' gifts |
| `take(gift)` | gives a `WgMysteryGift`, one of `gifts()` or `online_gifts()` |
| `gifts()`, `gift(id)` | your files' gifts, each a `WgMysteryGift` (`id`, `title_text()`, `items`, `pokemon`) |
| `online_gifts()` | the list's gifts, or your source's, that the player may take: await it; null without an answer |
| `is_online()` | true with a `url` or a source |
| `cancel()` | gives up the question asked to the list or the source |
| `has_received(id)`, `received()` | what was received, in order: each `{id, title, pokemon, items}`; `WgMysteryGift.title_in(title)` gives a title's text |
| `fingerprint(id, code)` | what `make_code.gd` prints |
| `source` | your `WgMysteryGiftSource`; none at first |
| `state()`, `restore(state)`, `reset()` | everything received, for a part of your own |

`receive_code()`, `receive()` and `take()` answer a `WgMysteryGiftResult`: its `status`, `is_received()`, `is_saved`, and `gift`, what was received as `received()` lists it.

| `status` | Meaning |
|---|---|
| `RECEIVED` | all of it is the player's |
| `UNKNOWN` | no gift has that code or that id |
| `ALREADY` | received before |
| `NO_BAG_ROOM`, `NO_POKEMON_ROOM` | no room for its items, or for its Pokémon: nothing received |
| `FAILED` | it could not be given: nothing received, the log says why |
| `NO_ANSWER` | the list or the source did not answer |
| `CANCELLED` | the question was given up |

Signal `gift_received(gift)`: a gift came, just before the game is saved. What your handler changes, a flag for instance, is saved with it. If your handler fills the bag or the boxes while the gift is being given, all of the gift is taken back (`FAILED`); what the quests and the Pokédex counted stays counted.

## Check it

Write a gift without a code and call `Wildgrass.mystery_gifts.receive(&"spring26").is_received()` twice from a script: true, then false. Load the game: the gift is there, and it is still refused.

For a list, serve a folder of your computer (`python3 -m http.server 8000`), set `"url": "http://localhost:8000/gifts.json"` and call `online_gifts()`: the log says why if it is null. Set the real address before you publish the game.

## See also

- [Give or take an item](Give-or-take-an-item), [Give the player a Pokémon](Give-the-player-a-Pokemon): giving without a gift.
- [Save the game](Save-the-game): the `mystery_gifts` part, written once a gift is received.
