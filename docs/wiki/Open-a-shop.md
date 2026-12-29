This page covers shops: opening one from an event or a script, the prices, limited shops and their stocks, what the screen asks, what the player bought, selling from the bag, Pokémon shops, and shops paid in tokens or points.

> **Example:** the Viridian Mart's clerk sells Poké Balls, Potions and Antidotes at their prices. On the second floor of a department store, a collector sells one Choice Scarf and three Life Orbs: once sold, they are gone, even after a save.

## Principle

`Wildgrass.shops` (a `WgShopsService`) works out what a shop shows and how many the player may buy; the `shop` screen (`WgShopScreen`) asks and buys. The money is the bag's (`Wildgrass.bag.money`), unless the shop has a [currency of its own](#a-shop-in-another-currency).

- **A shop's goods** are item ids, or the id of a **limited shop** you stocked. Each shows at its item's `price`, or the one you give.
- **Not shown:** an unknown item (logged), one at a price of 0 or less, and one not `consumed` the bag already holds (a TM, a key item). A shop with nothing to show does not open.
- **Buying an item `consumed`** asks how many, from 1 to the most (what the money pays for, no more than the bag takes, nor than is left), the cost shown beside the number; then Yes or No.
- **Buying an item not consumed** asks Yes or No for one; a TM (kind `tech`) says its number and move.
- **Bought:** "thank you", then the money taken, the `buy` sound, the items in the bag (silently: no jingle), and the bonus: one Premier Ball for every ten balls bought at once (the `shops` config's `bonus`).
- **A limited shop** keeps a count of each item; buying counts down, an item at 0 leaves. Its stocks are saved with the game (part `shops`).
- Cancel leaves. The screen closes itself once nothing is left to show (sold out).
- With the mouse, hovering a line puts the cursor on it and a click buys it. The wheel moves through the list and the right button leaves.
- **A Pokémon shop** sells Pokémon, one at a time, Yes or No; one bought joins the party, or a box when the party is full. With no room in the boxes either, it is refused and nothing is taken.
- **Selling** is the bag's `sell` mode: an item sells for half its price, rounded down (the `shops` config's `sell_rate`); at 0, it cannot be sold.

## Where things go

| What | Where | Format |
|---|---|---|
| An item's price | the item's `price` (see [Add an item](Add-an-item)) | whole number |
| The bonus | `res://config/shops.json` or `.tres` | `WgShopsConfig`: `bonus` |
| The `buy` sound | `res://config/audio.json` (see [Play music and sounds](Play-music-and-sounds)) | role `buy` |
| The screen | `wildgrass/screens/shop` (see [Replace a screen](Replace-a-screen)) | a scene whose root extends `WgShopScreen` |
| The words | your translations | keys `wg.shop.*` (below) and `wg.money.amount` |

## Steps

1. **Price your items.** Give each item sold a `price` above 0.
2. **Open a shop from an event.** Add the command `WgEventShop` to the clerk's page: `goods` (item ids), `prices` (item id → price, to sell some cheaper or dearer), `currency` (empty: money). The event waits until the shop closes (see [Event commands](Event-commands)).
3. **Or from a script**, to know what was bought:

   ```gdscript
   var shop := Wildgrass.shops.open([&"poke_ball", &"potion"], {"prices": {&"poke_ball": 180}})
   if shop != null:
   	await shop.closed
   	if shop.bought.is_empty():
   		await say("Come again!")
   ```

   `open()` returns the screen, or null when there is nothing to show.
4. **Make a limited shop**, once, before it opens (a script run at the start of the game, or by the event the first time):

   ```gdscript
   if not Wildgrass.shops.has(&"collector"):
   	Wildgrass.shops.stock(&"collector", {&"choice_scarf": 1, &"life_orb": 3})
   var shop := Wildgrass.shops.open(&"collector", {"background": false})
   ```

5. **Let the player sell.** Your clerk's event asks Buy or Sell itself (a choice), then opens the bag to sell:

   ```gdscript
   var bag := Wildgrass.screens.open(&"bag", {"mode": &"sell"})
   await bag.closed
   ```

   The bag shows the `bag` config's `sell_pockets` (by default all but the key items and the Favourites), each item's selling price below the list. Confirm on an item asks how many, from 1 to what the bag holds, the money beside the number; then Yes or No. Sold: the items leave the bag, the money comes. An item at a selling price of 0 is refused; with the money at its most (`max_money`), the `buzzer` sounds.
6. **Open a Pokémon shop:**

   ```gdscript
   var shop := Wildgrass.shops.open_pokemon([
   	{"species": &"pikachu", "price": 2500, "level": 50},
   	{"species": &"meowth", "price": 500, "level": 15, "form": 1},
   ])
   ```

   An entry is `{species, price, level, form, …}`, any option of `Wildgrass.pokemon.make()` (`nickname`, `shiny`…); `level` 5 if none. The screen shows each one's name and price; below, its icon, name, level (`wg.party.level`) and genus. A limited Pokémon shop: `Wildgrass.shops.stock_pokemon(&"daycare", [{"species": &"eevee", "price": 1000, "count": 2}])`, then `open_pokemon(&"daycare")`. Its `bought` lists species.
7. **Write the words** in your translations:

   | Key | Said | Values |
   |---|---|---|
   | `wg.shop.no_money` | a good the money does not pay for | |
   | `wg.shop.full` | the bag takes no more of it | |
   | `wg.shop.how_many` | how many, with the number | `{item}` (plural), `{vowel}` (its name begins with A, E, I, O, U, Y: for an article) |
   | `wg.shop.confirm` | once the number is chosen | `{count}`, `{item}` (its name for the count), `{money}` |
   | `wg.shop.one` | an item not consumed, or a Pokémon | `{count}` (1), `{item}`, `{money}` |
   | `wg.shop.tm` | a TM | `{number}` (the figures of its name), `{move}`, `{money}` |
   | `wg.shop.thanks` | as the money is taken | |
   | `wg.shop.bonus` | with the bonus | `{count}`, `{item}` |
   | `wg.shop.held`, `wg.shop.in_stock` | below the list: held, left | `{count}` |
   | `wg.shop.sell_how_many` | selling: how many, with the number | `{item}` (plural), `{vowel}` |
   | `wg.shop.sell_confirm` | selling: once the number is chosen | `{count}`, `{item}`, `{money}` |
   | `wg.shop.sold` | sold | `{count}`, `{item}`, `{money}` |
   | `wg.shop.cannot_sell` | an item at a selling price of 0 | `{item}`, `{count}` (1) |
   | `wg.shop.no_room` | a Pokémon with no room for it in the party nor the boxes | |

   A value `{money}` is written as your language writes money (see [Translate your game](Translate-your-game)).

## A shop in another currency

A prize counter takes tokens, a tower's clerk takes points. Two things: a service of yours that knows the currency, and the shop opened with its name. Your ordinary shops do not change.

1. Create `res://scripts/game_shops.gd`. Here the tokens are a story value, so they are saved with the game:

   ```gdscript
   extends WgShopsService

   const WORDS := {
   	"wg.money.amount": "shop.tokens",
   	"wg.money.title": "shop.tokens_title",
   	"wg.shop.no_money": "shop.no_tokens",
   	"wg.shop.confirm": "shop.confirm_tokens",
   	"wg.shop.one": "shop.one_tokens",
   }


   func money() -> int:
   	return int(Wildgrass.story.value(&"tokens")) if currency == &"tokens" else super()


   func pay(amount: int) -> bool:
   	if currency != &"tokens":
   		return super(amount)
   	if amount > money():
   		return false
   	Wildgrass.story.set_value(&"tokens", money() - amount)
   	return true


   func money_text(key: String) -> String:
   	return WORDS.get(key, key) if currency == &"tokens" else key
   ```

2. In *Project Settings*, set `wildgrass/services/shops` to `res://scripts/game_shops.gd` (see [Configure the engine](Configure-the-engine)).
3. Write the words in your translations: `shop.tokens` "{money} tokens", `shop.no_tokens` "You don't have enough tokens.", `shop.confirm_tokens` "{count} {item} for {money} tokens?"…
4. Open the shop with its `currency`, and its prices in it:

   ```gdscript
   Wildgrass.shops.open([&"rare_candy"], {"currency": &"tokens", "prices": {&"rare_candy": 30}})
   ```

   `open_pokemon()` takes it too, and the command `WgEventShop` has the field.

`currency` is the one of the shop open. The engine reads it from the screens each time: a message or a screen over the shop changes nothing, and once the shop is closed, or gone in any other way, it is empty again. There is nothing to put back.

**To sell in it too**, open the bag with it, and answer three more methods:

```gdscript
Wildgrass.screens.open(&"bag", {"mode": &"sell", "currency": &"tokens"})
```

```gdscript
func earn(amount: int) -> void:
	if currency == &"tokens":
		Wildgrass.story.set_value(&"tokens", money() + amount)
	else:
		super(amount)


func max_money() -> int:
	return 9999 if currency == &"tokens" else super()


func sell_price(id: StringName) -> int:
	return super(id) / 100 if currency == &"tokens" else super(id)
```

| Method to override | Answers | By default |
|---|---|---|
| `money()` | what the player has | the bag's money |
| `pay(amount)` | takes it; false, nothing taken, if it cannot: "not enough" is said, nothing is given | `bag.spend()` |
| `earn(amount)` | gives it, for a sale | `bag.add_money()` |
| `max_money()` | the most the player may have: a sale stops there | the `bag` config's `max_money` |
| `money_text(key)` | the words for `key`: `wg.money.amount`, `wg.money.title` (Studio's look), `wg.shop.no_money`, `confirm`, `one`, `tm`, `sell_confirm`, `sold` | `key` |

A currency your service does not know is paid in money: `super()` answers for it. With no service of yours at all, the log says so once.

## The `shops` config

| Field | Default | Meaning |
|---|---|---|
| `bonus` | `{"kind": "ball", "every": 10, "item": "premier_ball"}` | one `item` for every `every` items of kind `kind` bought at once, if the bag takes it; `{}`: none |
| `sell_rate` | `0.5` | the part of an item's price the bag is paid for one sold, rounded down |

## Shops in code

| Call on `Wildgrass.shops` | Does |
|---|---|
| `open(goods, options)` | opens the `shop` screen and returns it, or null; options `prices`, `currency`, `background` (true) |
| `lines(goods, prices)` | what it would show: `{id, price, count}`, `count` -1 outside a limited shop |
| `most(line)` | how many of a line the player may buy now |
| `stock(shop, counts, replace)` | makes a limited shop or adds to it: `{id: count}`, or `[ids]` for one each; one for an item not consumed |
| `unstock(shop, counts)` | takes counts away; `[ids]`: all of each |
| `stock_of(shop)`, `has(shop)` | its items and counts left; whether it was made |
| `sell_price(id)` | what the bag is paid for one; 0: it cannot be sold |
| `most_sold(id)` | how many the player may sell now: what the bag holds, no more than the money still takes |
| `currency` | what the shop open is paid in, or the bag open to sell; empty: money |
| `money()`, `pay(amount)`, `earn(amount)`, `max_money()`, `money_text(key)` | the money, in the `currency`; a game overrides them ([above](#a-shop-in-another-currency)) |
| `cost_options(price)` | a number asked's options showing what it comes to, in the `currency`: for a shop screen of yours |
| `sell(id, count)` | sells them: the items leave the bag, the money comes; false, nothing done, above `most_sold()` |
| `open_pokemon(goods, options)` | opens the `shop` screen on Pokémon: entries, or a limited Pokémon shop's id; `prices` by species |
| `pokemon_lines(goods, prices)` | what it would show: copies of the entries, `count` -1 outside a limited shop |
| `stock_pokemon(shop, entries, replace)` | makes a limited Pokémon shop or adds to it: one entry per species and form, sorted by number then form |
| `unstock_pokemon(shop, entries)` | takes `{species, form, count}` away; no count: all of it |
| `pokemon_stock_of(shop)`, `has_pokemon(shop)` | its entries left; whether it was made |

Signal `changed(shop)`: a limited shop's stock changed. Once closed, the screen's `bought` lists the items (or species) bought, each once, in order; `sold_out` says it closed itself. A price given at opening a limited shop is for that visit: the stock keeps its own.

## In a Studio project

The `wg.shop.*` keys say Studio's lines (file 11's buying, file 22's selling, "In stock : " of 9003), in each of its languages: nothing to translate. Studio's scripts open and stock shops with the words after `shop.`: `await shop.open_shop([&"poke_ball", &"potion"], {&"poke_ball": 180})`, then `gv(Var.TMP1)` says what was bought (see [Studio: write scripts by hand](Studio-Write-scripts-by-hand)).

To draw the shop as Studio does, point *wildgrass/screens/shop* to `res://addons/wildgrass/studio/look/studio_shop_screen.tscn` ([Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)); Studio's bag then shows the selling price and ": sell" when it opens to sell.

## Check it

Give the player money (`Wildgrass.bag.add_money(5000)` in a script), open the shop, and buy: the money shown follows. A limited shop's counts survive a save and a load. Open the bag to sell: the money comes back, half the price.

## See also

- [Add an item](Add-an-item): an item's `price`, `consumed`, `kind`.
- [Set up the bag](Set-up-the-bag): the `sell_pockets` and the bag screen's modes.
- [Show a message](Show-a-message): the number asked and its `cost`.
- [Event commands](Event-commands): `WgEventShop`.
- [Studio: what runs](Studio-What-runs): a Studio project's Shop Processing.
