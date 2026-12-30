This page covers messages: saying, asking a question or a number, the options of a message, every message tag, portraits, the money window, the message box and its frames, and the `dialogue` config.

> **Example:** the nurse says "Welcome to the Pokémon Center!" with her portrait beside the box, asks "Shall I heal your Pokémon?" with Yes and No, then plays the healing jingle and says "Your Pokémon are fit again!".

## Principle

`Wildgrass.dialogue` writes messages letter by letter in the message box, page by page, and returns once the player has read them.

- **Await it.** `say()` returns when the last page is read; `ask()` returns the index of the choice taken.
- **One box for the game.** It stays open between messages said one after another and closes at the end of the frame in which the last one ended. A warp or a reload closes it once the screen is covered; crossing a seam into a linked map does not.
- **A message is a text or a translation key.** It is translated, then its placeholders are filled (`{player}`, see [Translate your game](Translate-your-game)), then the filter hook `message_text(text, options)` runs, then its tags are read.
- **Godot's BBCode works** (`[color=red]`, `[b]`, `[wave]`…), letter by letter too.
- The player answers with the config's actions: `ui_accept` goes on, `ui_cancel` cancels, arrows move.

## Where things go

| What | Where | Format |
|---|---|---|
| Paces, actions, frames | `res://config/dialogue.json` or `.tres` | `WgDialogueConfig` |
| Your own box | a scene inheriting `res://addons/wildgrass/dialogue/message_box.tscn` | `WgMessageBox`; set *wildgrass/screens/message_box* to it |
| A frame style | your Theme | type variation `MessageFrame_<style>` (a `PanelContainer`) |
| A speaker's frame style | your Theme | type variation `MessageSpeaker_<style>` |
| A text font | your Theme | type variation `MessageText_<font>` (a `RichTextLabel`) |
| Portraits and insets | `res://graphics/` (*wildgrass/paths/graphics*) | `.png`, named without the extension: `faces/nurse` |
| The engine's words | your translations | `wg.yes`, `wg.no`, `wg.money.title`, `wg.money.amount` (`{money}`) |

## Steps

1. **Say it.**

   ```gdscript
   await Wildgrass.dialogue.say("Welcome to the Pokémon Center!", {"speaker": "Nurse", "portrait": "faces/nurse"})
   ```

2. **Ask.** `confirm()` shows Yes and No and returns true for Yes; cancel answers No.

   ```gdscript
   if await Wildgrass.dialogue.confirm("Shall I heal your Pokémon?"):
       Wildgrass.party.heal()
       await Wildgrass.dialogue.say("[jingle=heal]Your Pokémon are fit again!")
   ```

3. **Offer several choices.**

   ```gdscript
   var picked := await Wildgrass.dialogue.ask("Which one?", ["Bulbasaur", "Charmander", "Squirtle"], {"cancel": -1})
   ```

   A choice is a text, or `{"text": "Mew", "disabled": true}`: shown, never taken. Its BBCode is read: `[lb]` writes a bracket, and its first `[color=…]` colours the whole choice.

   The mouse picks one too. Hovering a choice selects it and a click takes it. The wheel goes round the choices, and the right button gives the `cancel` answer.
4. **Ask a number.** It returns the number, or `null` when cancelled.

   ```gdscript
   var count: Variant = await Wildgrass.dialogue.ask_number("How many?", {"min": 1, "max": 10, "default": 1})
   if count != null:
       Wildgrass.bag.add(&"potion", count)
   ```

   With the mouse, the wheel changes the number and the right button cancels it. A click on the box or on the number gives it.

5. **Restyle the box** if you want: in the FileSystem dock, right-click `addons/wildgrass/dialogue/message_box.tscn`, *New Inherited Scene*, change its font, frame and margins, save it as `res://screens/message_box.tscn`, then set *wildgrass/screens/message_box* to it (see [Replace a screen](Replace-a-screen)).

## Options

The last argument of `say()`, `ask()`, `confirm()` and `ask_number()`. An unknown option is logged.

| Option | Default | Does |
|---|---|---|
| `speaker` | none | the name shown beside the box, translated |
| `speaker_color` | the label's | the name's `Color` |
| `portrait` | none | a picture beside the box: a `Texture2D` or a name in the graphics folder; or several, an array of `{"picture", "x", "opacity", "mirror"}` (`x` in game pixels from the left, from the right if negative; `opacity` 0 to 255) |
| `inset` | none | a picture inside the frame at the text's top left, the text beside it (a town's sign) |
| `style` | `Wildgrass.dialogue.style` | the frame: the theme type variation `MessageFrame_<style>` |
| `speaker_style` | the config's `speaker_style`, else the frame the player picked | the speaker's frame: `MessageSpeaker_<style>`; the scene's own where your Theme has none for the player's |
| `place` | `bottom` | `top`, `middle` |
| `align` | `left` | `center`, `right` |
| `font` | the scene's | the text's font: the theme type variation `MessageText_<font>` |
| `narration` | false | a gesture or a thought told: no speaker, the whole message in italics |
| `money` | false | the player's money in a window at the top right of the screen |
| `values` | none | placeholders for this message alone: `{"values": {"item": "potion_name"}}` fills `{item}` (each translated) |
| `auto` | 0 | seconds after the last page before going on by itself |
| `locked` | false | once written, the key does nothing (with `auto`) |
| `skip` | false | once written, goes on at once without the key |
| `hold` | false | returns once written; the box stays until the next message or `close()` ("Saving…") |
| `walk_away` | false | a direction key other than the one faced ends the message and the player walks that way (signs) |
| `screen` | `message_box` | another screen extending `WgMessageBox` |
| `default` | 0 | `ask()`: the choice selected first; `ask_number()`: the number shown first (`min`) |
| `cancel` | the last choice | `ask()`: what cancel answers; `-1` cancel does nothing; the number of choices, an answer of its own |
| `min`, `max` | 0, 99 | `ask_number()`: the range; up and down by one, left and right by ten, wrapping |
| `can_cancel` | true | `ask_number()`: false, cancel does nothing |
| `cost` | none | `ask_number()`: the price of one; the number × it shown at the number's right, as money (a shop's count) |
| `cost_text` | `money_amount_text` | `ask_number()`: the words of the `cost`, a text or a key with `{money}` |

`next_message(options)` gives options to the next message only, over its own (a frame for one message, `skip` for a gift's line). They wait for it through a warp; a battle drops them.

In an event's list, `WgEventMessageWindow` does the same for one message, and `WgEventMessageStyle` gives a frame to every message of the lists until changed (`Wildgrass.events.message_style`; empty for the player's).

## Tags

Taken out of the text and run when writing reaches them, in order, once.

| Tag | Does | Page |
|---|---|---|
| `[page]` | starts a new page | |
| `[pause=0.5]` | stops writing that many seconds | |
| `[speed=2]` | writes 2 times faster until the end; `[speed]` alone: back to normal | |
| `[speed=60/s]` | writes 60 letters a second until the end, whatever the player's speed; `[speed]` alone: back to the player's | |
| `[wait]` | stops writing until the confirm key | |
| `[speaker=Name]`, `[speaker_color=#ff8000]`, `[align=center]` | the option, in the message's own words (each language its own) | |
| `[portrait=name,x,opacity,mirror]` | adds a portrait; all but the name optional, `mirror` the word | |
| `[inset=name]` | the inset picture | |
| `[picture=icons/713]`, `[picture=name,dx,dy]` | a picture of the graphics folder written in the line, as wide as itself; the line keeps its height, the picture drawn from its top (moved `dx`, `dy`), over the next line if taller; one letter for writing | |
| `[money]` | the money window | |
| `[narration]` | the option `narration`: `[narration]Dad looks at his hands.` | |
| `[walk_away]`, `[style=name]` | the options `walk_away` and `style`, for that message | |
| `[flag=name]`, `[unflag=name]`, `[reload]` | sets, clears a flag; reloads the map once the box closes | [Set story flags](Set-story-flags) |
| `[give=potion]`, `[give=potion*3]` | gives the item and says it, as the game's voice (no speaker) | [Give or take an item](Give-or-take-an-item) |
| `[reveal=lab_key]` | shows the item over the message without giving it | [Give or take an item](Give-or-take-an-item) |
| `[take=potion]`, `[take=potion*3]` | takes the item | [Give or take an item](Give-or-take-an-item) |
| `[jingle=name]`, `[sound=name]`, `[cry=species]`, `[cry=species:form]` | plays a jingle (the message does not go on before it ends), an effect, a cry | [Play music and sounds](Play-music-and-sounds) |
| `[look_to=3]` | the player turns toward event 3 of the map | [Add an event](Add-an-event) |

A picture in a line, and a line read slowly:

```gdscript
await Wildgrass.dialogue.say("Oh, your Bag has a [picture=pictures/pocket-keys]Key Items Pocket!")
await Wildgrass.dialogue.say("[speed=60/s]How much lunch could a Munchlax munch?")
```

Godot's `[img]` works too, but makes its line as tall as the picture: `[picture]` leaves the lines where the text puts them, so a tall icon can hang over a line the text leaves room on.

**Your own tag:** `Wildgrass.dialogue.add_tag(&"quake", _on_quake)`. The callable gets the value as a `String` (`[quake=2]` gives `"2"`); if it returns a signal, writing waits for it. `add_tag(name, callable, true)` makes it narrate: the message shows no speaker. A name of Godot's BBCode (`shake`, `wave`, `color`…) or one already taken is refused, logged. An unknown tag is shown as text and logged.

A text a hook puts into a message goes through `WgDialogueService.escape()` first, so a `[` in a nickname stays text.

## The box

`WgMessageBox` is the screen `message_box`. Its fields, in the Inspector of your inherited scene:

| Field | Default | |
|---|---|---|
| `frame`, `text`, `speaker`, `speaker_name`, `portrait`, `waiting`, `inset`, `choices`, `choice_cursor`, `number`, `number_value`, `number_digits`, `number_cost`, `number_cost_amount`, `money`, `money_title`, `money_amount` | the engine scene's nodes | paths to the nodes; the optional ones may be missing |
| `money_title_text`, `money_amount_text` | `wg.money.title`, `wg.money.amount` | the money window's words; the amount's also write a number's cost |
| `arrange` | true | places the frame by `place`, and the rest around it; off: your scene's layout |
| `margin` | 4 | game pixels between the frame and the screen's edge |
| `beside_gap` | 0 | between the frame and the choices or the number |
| `inset_gap` | 4 | between the inset and the text |
| `number_by_digit` | false | a number entered one digit at a time: left and right choose a digit, up and down change it |
| `chosen_digit_color` | gold | the digit chosen |
| `fade_in`, `fade_out` | 0 | seconds the box takes to appear and to go |

A box of your own may override `_faded_in()` (what else fades in), `_place_inset()`, `_show_number()` and `_place_number()` to draw those its way.

**Frames.** `style` sets `theme_type_variation` on the frame: define `MessageFrame_sign` in your Theme and every sign uses it. The player picks a frame in the options from the config's `frames`; `Wildgrass.dialogue.style` holds it.

**Italics.** `[i]…[/i]` writes in the Theme's `italics_font` of `RichTextLabel`. Studio's look gives its fonts one, leaning by whole pixels. In a Theme of your own that sets a default font, set `italics_font` too (a `FontVariation` of your font, its transform leaning): without it, italics look like the rest.

**Fonts.** `font` sets `theme_type_variation` on the text the same way: define `MessageText_runes` in your Theme (based on `RichTextLabel`, with its `normal_font`, `bold_font`, `italics_font` and their sizes) and `say("…", {"font": "runes"})` writes in it. For every message of the events until changed, set `Wildgrass.events.message_font = "runes"` (`""` gives the text's own back).

## The `dialogue` config

```json
{
	"letters_per_second": 50,
	"advance": "page",
	"max_choices": 6,
	"frames": [{"style": "", "name": "options.frame.plain"}, {"style": "gold", "name": "options.frame.gold"}]
}
```

| Key | Default | |
|---|---|---|
| `letters_per_second` | 50 | 0 writes each page at once; the options change it (`Wildgrass.dialogue.letters_per_second`) |
| `advance` | `page` | `page`: the box clears for the next lines; `scroll`: lines slide up one by one |
| `scroll_speed` | 60 | game pixels a second, for `scroll` |
| `max_choices` | 6 | choices shown at once; more scroll |
| `choices_on_top` | `""` | a story condition: while it holds, a question's choices stand at the screen's top left; empty, never |
| `actions` | `confirm` `ui_accept`, `cancel` `ui_cancel`, `up` `ui_up`, `down` `ui_down`, `left` `ui_left`, `right` `ui_right` | the input actions of the box (see [Change the controls](Change-the-controls)) |
| `repeating` | `["up", "down", "left", "right"]` | keys that repeat when held, on any screen |
| `repeat_delay`, `repeat_interval` | 0.35, 0.11 | seconds before a held key repeats, then between repeats |
| `frames` | none | the frames the player may pick: `{"style", "name"}`, `name` a text |
| `speaker_style` | `""` | the frame of every speaker's name (`MessageSpeaker_<style>`); empty: the one the player picked |
| `colors` | none | numbered text colors (`"#rrggbb"`), for a Studio project's scripts; the engine's box does not read them |

## The dialogue in code

`Wildgrass.dialogue` is a `WgDialogueService`.

| Call | Does |
|---|---|
| `say(text, options)`, `ask(text, choices, options)`, `confirm(text, options)`, `ask_number(text, options)` | see above |
| `next_message(options)` | options for the next message only |
| `hold_until(signal)` | the message shown does not go on before `signal`; its arrow shows then, and the key pressed meanwhile makes no sound |
| `lock_current(seconds)` | the message under way goes on by itself after `seconds` |
| `close()` | closes the box now; pending messages return, questions answer their `cancel` |
| `is_busy()`, `is_open()` | a message under way or waiting; the box shown |
| `add_tag(name, callable, narrates)`, `remove_tag(name)`, `tag_names()` | message tags |
| `escape(text)` | `[` written `[lb]` |
| `style`, `letters_per_second`, `box`, `config()` | the default frame, the pace, the box shown |

Signals: `opened`, `page_shown`, `advanced`, `message_finished`, `choice_moved(index)`, `choice_made(index)`, `choice_refused(index)`, `closed`. Hang sounds and animations from them.

## Check it

A wrong option, tag, colour or portrait logs a warning on the `dialogue` channel; a portrait not found is reported as a missing asset (see [Read the log](Read-the-log)).

## See also

- [Add an NPC](Add-an-NPC) and [Add a sign](Add-a-sign): what the player talks to.
- [Translate your game](Translate-your-game): keys and placeholders in messages.
- [Add an option](Add-an-option): the text speed and the frame the player picks.
- [Event commands](Event-commands): messages and choices in an event's list.
