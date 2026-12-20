This page covers the trainer card: the pause menu's entry, what the card shows, its badges' and player's pictures, and drawing it your own way.

> **Example:** in the pause menu, the button after the Bag says the player's name. Chosen, the card shows "Remi", "ID No. 56789", "Money: 950", "Badges: 2", "Time: 1:02" and the day the game started, the player's picture, and eight badge slots, the two won showing their pictures.

## Principle

The trainer card is a screen, `trainer_card` (`WgTrainerCardScreen`). The pause menu opens it from its entry `trainer_card`, after the Bag and before the Options (see [Add a menu entry](Add-a-menu-entry)).

- It writes, as it opens: the trainer's name, the id's last five digits, the money (`Wildgrass.bag.money`), the badges won, the play time (`Wildgrass.clock`, as the save cards) and the day the game started.
- The day a game started is kept as a new game is made, and saved with it. A game saved before the engine kept it has no date: the card writes none.
- Each badge the `trainer` config lists has a slot, in order. A won badge shows its picture, from the screen's `badge_pictures` (see [Give badges](Give-badges)).
- The player's picture is the look's `card` one, the boy's or the girl's (see [Change the player's look](Change-the-player-look)). Without one, no picture.
- Cancel closes it, back to the menu, as does the mouse's right button. It reads no file as it opens: its pictures are textures the scene and the look already hold.

## Where things go

| What | Where | Format |
|---|---|---|
| When the entry shows | `res://config/trainer.json` or `.tres` | `WgTrainerConfig`, field `card_condition` |
| The badges' pictures | your card scene, inheriting the engine's | `badge_pictures`, badge id → texture |
| The player's picture | the look, `boy` and `girl` | the state `card` |
| Your own card | *Project Settings*: *wildgrass/screens/trainer_card* | the scene's path |
| The card's words | your translations | the keys below |

## Steps

1. **Give the card's words** in your translations:

   | Key | Example | Values |
   |---|---|---|
   | `wg.menu.trainer_card` | {player} | the menu's button |
   | `wg.card.id` | ID No. {id} | `{id}`: five digits |
   | `wg.card.money` | Money: {money} | |
   | `wg.card.badges` | Badges: {badges} | |
   | `wg.card.time` | Time: {time} | `{time}`: `h:mm` |
   | `wg.card.started` | Started on {day}/{month}/{year} | each a number; write them in your language's order |

2. **Give the badges their pictures.** *Scene → New Inherited Scene…*, pick `res://addons/wildgrass/party/trainer_card_screen.tscn`, and in the Inspector, under *Pictures*, fill `badge_pictures`: `boulder` → `boulder.png`, and so on. Save it as `res://screens/trainer_card_screen.tscn`, then point *wildgrass/screens/trainer_card* to it (see [Replace a screen](Replace-a-screen)).
3. **Give the player's picture.** In your `WgPlayerLook`, add the key `card` to `boy` and to `girl`, each with the picture of that trainer.
4. **Show the entry only once the player has the card**, if you want: `res://config/trainer.json`:

   ```json
   { "card_condition": "has_card" }
   ```

   Then `Wildgrass.story.set_flag(&"has_card")` when it is given. Empty, the entry always shows.

## The trainer config

| Field | Default | Meaning |
|---|---|---|
| `badges` | `["badge_1", …, "badge_8"]` | the badges, in the card's order (see [Give badges](Give-badges)) |
| `card_condition` | `""` | the menu's entry shows while it holds; empty: always |

## The card screen

`WgTrainerCardScreen`, in the Inspector:

| Group | Fields |
|---|---|
| *Nodes* | `name_label`, `id_label`, `money_label`, `badges_label`, `time_label`, `started_label` (each a `Label`), `picture` (a `TextureRect`), `badge_row` (a `Container`, given a `TextureRect` per badge) |
| *Pictures* | `badge_pictures` |
| *Texts* | `id_text`, `money_text`, `badges_text`, `time_text`, `started_text` (`wg.card.…`) |

A node missing is left out. To draw the card your own way, override `_show()` and read `card()`:

| Key of `card()` | Value |
|---|---|
| `name`, `id` | the trainer's name; the id's last five digits |
| `money`, `badges`, `seconds` | the money; how many badges; the play time in seconds |
| `won` | each badge of the config, in order: won or not |
| `started` | `{day, month, year}`; empty for an older save |
| `picture` | the look's `card` picture, or null |

On `Wildgrass.trainer`, `started` is the computer's time when the game was made (Unix seconds, 0 for an older save) and `started_date()` its day in the computer's time zone.

## In a Studio project

The Studio module draws the card as Studio does (`WgStudioTrainerCardScreen`, see [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)): its panels, the player's picture, region 1's eight badges, its texts and its words. The picture is `interface/tcard/<base>_m.png` and `_f.png` of the look `$game_player.set_appearance_set(base)` sets, else `<base>.png` for both, read from the *wildgrass/paths/graphics* folder (`res://graphics/`); the import copies every `tcard` picture into the look's `interface_folder`, the same folder while it is the default `res://graphics/interface/`.

## Check it

Start a new game, open the pause menu and choose the button with the player's name: the card shows today's date and "Badges: 0". Give a badge (see [Give badges](Give-badges)) and open it again: its slot shows its picture.

## See also

- [Give badges](Give-badges): the badges and their config.
- [Add a menu entry](Add-a-menu-entry): the menu's entries.
- [Change the player's look](Change-the-player-look): the `card` picture.
- [Replace a screen](Replace-a-screen): your own card.
