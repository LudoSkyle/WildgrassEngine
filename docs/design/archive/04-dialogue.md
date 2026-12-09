# Feature 4 — Dialogue

Status: implemented.

Messages written letter by letter in a box; questions with choices; talking
to what the player faces: signs, things to examine. Texts and languages are
feature 5, characters of the map feature 6, story conditions feature 7.

## Saying something

```gdscript
await Wildgrass.dialogue.say("Welcome to the [color=red]Pokémon Center[/color]!")
await Wildgrass.dialogue.say("I'm Alix.", {"speaker": "Alix", "speaker_color": Color.RED})
var answer := await Wildgrass.dialogue.ask("Shall I heal your Pokémon?", ["wg.yes", "wg.no"])
if await Wildgrass.dialogue.confirm("Save the game?"):   # Yes / No, cancel = No
	pass
```

**Portraits**, one picture or several:

```gdscript
# One, beside the frame: a picture's name in the graphics folder…
await Wildgrass.dialogue.say("Hello!", {"portrait": "faces/ann"})
# …or a texture of the game's own.
await Wildgrass.dialogue.say("Hello!", {"portrait": preload("res://ann_smiling.png")})
# Several, each a dictionary: where (x), how clear (opacity), turned (mirror).
await Wildgrass.dialogue.say("Look!", {"portrait": [
	{"picture": "faces/ann", "x": 80},
	{"picture": "faces/bob", "x": -80, "opacity": 128, "mirror": true},
]})
```

- `say()` returns once the player has read the last page. `ask()` returns the
  index of the choice taken.
- **The box stays open between messages**: it closes at the end of the frame
  in which the last one ended, unless another `say()` or `ask()` follows.
  `await say(a)` then `await say(b)` never makes it flicker.
- A message goes through `tr()`, then `Wildgrass.texts.format()` (feature 5:
  names, keys, gendered words), then the filter hook
  `message_text(text, options)`, then its tags are read (below). Speakers and
  choices go through `tr()` and `format()` too. A handler may change
  `options` (a speaker named in the text itself). **What a handler puts in
  goes through `Wildgrass.dialogue.escape()`** (`[` → `[lb]`): a nickname
  written `[page]` stays text.
- `close()` closes the box at once. A pending `say()` returns, a pending
  `ask()` returns `cancel` (or `-1`); so they do if the box is freed, or a warp
  or a reload happens during the message, which closes it. Crossing a seam
  keeps it.
- A translation that loses a game tag of its source is logged as an error
  (feature 7).
- **The key that ends a message never starts something else**: the press that
  closes a sign does not read it again, whenever Godot closes the box in that
  frame (`Wildgrass.screens.took_input()`).

| Option | Default | |
|---|---|---|
| `speaker` | none | name shown beside the box, through `tr()` |
| `speaker_color` | the label's | |
| `portrait` | none | one picture shown beside the box: a `Texture2D`, or a file's name in the graphics folder (`faces/ann`, `.png` if none); or several, an array of dictionaries `{"picture", "x", "opacity", "mirror"}` (all but the picture optional: its middle `x` game pixels from the left, or from the right if negative; 0 to 255; turned). See *Portraits* |
| `style` | `Wildgrass.dialogue.style` | see the box |
| `speaker_style` | the scene's | the speaker's frame: its `theme_type_variation` `MessageSpeaker_<style>` |
| `place` | `bottom` | `top`, `middle` |
| `auto` | `0` | seconds after the last page before going on without the key (battles) |
| `hold` | `false` | returns once written; the box stays until the next message or `close()` (“Saving…”) |
| `locked` | `false` | once written, the key does nothing: with `auto`, the message goes on by itself |
| `values` | none | placeholders of this message alone, `{"item": "Potion"}`, read before the texts' own; each is a label, translated, and may hold placeholders (an item's name) |
| `walk_away` | `false` | a direction other than the one faced ends the message, and the player walks on that way (signs) |
| `screen` | `message_box` | another screen extending `WgMessageBox` (a battle's box) |
| `align` | `left` | `center`, `right`: the text's alignment |
| `font` | the scene's | the text's font: its `theme_type_variation` `MessageText_<font>` (a `RichTextLabel` variation of the box's Theme); none defined, the text's own. A game's lasting font is the events' `message_font` |
| `inset` | none | a picture inside the frame, at the text's top left, the text beside it (a place's sign): a `Texture2D` or a file's name in the graphics folder. See the box |
| `money` | `false` | the player's money shown beside the box, at the top right of the screen (a shop's prices) |
| `skip` | `false` | once written, goes on at once without the key or the arrow, a hold asked on the way (a jingle) going with it; a pause at its end is served first, its pages still wait for the key, a question or a number still waits for its answer. Not `auto`: 0 there means never |

**In the message's own words**, each language its own, a message may set
`[speaker=Name]`, `[speaker_color=#ff8000]`, `[align=center]`, `[money]`,
`[inset=name]` and `[portrait=name,x,opacity,mirror]` (all but the name optional, `mirror` the
word): taken out of the text once its placeholders are filled, the last of
each winning, before the `message_text` hook, but each portrait added to
the others (the option's first). A colour, an alignment or a portrait's part
that is none is logged.

**The next message alone**: `next_message(options)` gives options to the
next message said or asked, over its own (a script's frame for the message
after it, `skip` for a gift's line). Given again before it, they add up;
kept until a message takes them, a map changed or a battle on the way
included, as the reference keeps its window's.

`is_busy()`: true while a message or a question is under way or waits its
turn (`is_open()`: while the box shows).

Signals: `opened`, `page_shown`, `advanced` (the key took the text on),
`message_finished`, `choice_moved(index)`, `choice_made(index)`,
`choice_refused(index)`, `closed`. Sounds and animations hang from them.

From Kotlin or C#: `call("say", …)`, then the `message_finished` signal.

## The box

A replaceable screen, `message_box`, extending `WgMessageBox` (`WgScreen`).
**One box for the game, as the reference keeps one window for its scene:**
the box a conversation ends with is kept (`keep_on_close`), hidden and
stopped, and opened again for the next one (`screens.reopen()`); a box of
another scene, set during play, replaces it. Opening it went from 1.5-2.8 ms
a conversation to 0.4 ms. Its choices' model button stays in it, hidden,
so a kept box holds no node out of the tree.
The engine's own scene uses Godot's default theme, no asset:

```
MessageBox (WgMessageBox)
├── Frame (PanelContainer)
│   └── Margin (MarginContainer)
│       └── Text (RichTextLabel)  BBCode on, no scrollbar
├── Speaker (PanelContainer)      optional
│   └── Name (Label)
├── Portrait (TextureRect)        optional; copied after it for more portraits
├── Inset (TextureRect)           optional: the `inset` picture in the frame
├── Waiting (CanvasItem)          optional: shown while a written page waits
├── Money (PanelContainer)        optional: the player's money (`money`)
│   └── Lines (VBoxContainer)
│       ├── Title (Label)         `wg.money.title`
│       └── Amount (Label)        `wg.money.amount`, `{money}`
└── Choices (VBoxContainer)       optional, with one Button as a model
```

A game restyles it by inheriting the scene (font, `StyleBoxTexture`,
margins) and pointing `wildgrass/screens/message_box` to it. `choices` may be
a frame holding the column of choices at any depth: the choices go beside
the model Button, the frame shows and moves as one; `choice_cursor` (a
`Control`, optional) is shown at the left of the selected choice. Node paths are
exports of `WgMessageBox`; `arrange = false` keeps the scene's own layout
instead of placing the nodes as below; `margin` parts the frame from the
screen's edge, `beside_gap` the choices or the number from the frame. Optional
nodes stay hidden when unused.

- **Letter by letter**, through `visible_characters`: BBCode and Godot's text
  effects keep working while the text is written.
  `Wildgrass.dialogue.letters_per_second` comes from the config and can be
  changed by the options; 0 writes each page at once.
- **The confirm action**, or a click on the box: text still being written →
  all of it at once; written → the text goes on, else the message ends.
- **How the text goes on** (`advance` in the config):
  - `page` (default): a page is as many lines as `Text` shows, laid out by
    Godot with its font, width and wrapping, so a page breaks where the text
    wraps anyway. The box clears and writes the next one.
  - `scroll`: the lines slide up one by one at `scroll_speed`, the next one
    written below, as in older games.

  Never a scrollbar. Each language breaks where it must, since layout follows
  `tr()`. How many lines: as many as `Text` is tall.
- **Fades** (`fade_in`, `fade_out` on the box, in seconds; 0 by default,
  at once): as a conversation opens the box, its text and the windows
  beside the frame (the speaker's, the portrait) go from clear to drawn,
  the frame drawn at once; the next messages of the conversation show at
  once. As a conversation ends, the whole box goes, then closes: the screen
  stays open meanwhile, so the player waits, but `say()` has returned; a
  message said meanwhile brings it back at once, and `close()` closes it
  at once. A `hold_until()` asked meanwhile holds nothing, as with a
  closed box: the conversation is over. A game's box adds what else fades
  in (`_faded_in()`).
- **Portraits** (`portrait`, `[portrait=…]`): each in the `Portrait` node or
  a copy of it made after it (`Portrait2`, `Portrait3`…), made once and kept;
  the ones a message does not ask hidden. Without `x`, side by side above
  the frame from its left (below it when the box is at the top); with it,
  their middle at `x`, on the same line. Opacity is the node's
  `self_modulate`, so the fade multiplies it; mirror its `flip_h`. A picture
  not found is left out and reported as a missing asset. A game's box
  places them its own way (Studio's, step 13 of feature 27).
- **The inset** (`inset`, `[inset=name]`): a picture in the `Inset` node,
  at the text's top left, the text beside it, `inset_gap` (4) apart: the
  text's style (`normal`) gets a left margin as wide as both, before its
  lines are counted, so centred and right-aligned text keep to the room
  left. The next message without it hides it and gives the text its own
  style again. It fades in with the text. Not found: none, and reported as
  a missing asset. A game's box places it its own way (`_place_inset()`;
  Studio's, step 15 of feature 27).

  ```gdscript
  await Wildgrass.dialogue.say("Library\nWhere books teach you.", {"inset": "pictures/city/library"})
  ```
- **The money** (`money`, `[money]`): its window at the top right of the
  screen, `margin` from its edges, wherever the box stands, its words
  written as the message opens (`wg.money.title`, `wg.money.amount` with
  `{money}`); the next message without it hides it. It fades in with the
  text.
- **`place`** moves the box; the speaker's name sits above it, below when the
  box is at the top.
- **`style`** sets `theme_type_variation` on `Frame`: a game draws a sign's
  frame as a variation of its Theme, `"sign"` → `MessageFrame_sign`. None
  defined: the default frame. `Wildgrass.dialogue.style` is the default, for
  a frame the player picks in the options.
- **`font`** sets `theme_type_variation` on `Text`, as `style` on `Frame`:
  `"5"` → `MessageText_5`, its fonts (`normal_font`, `bold_font`…) and
  line separation the Theme's. The next message without it gives the text
  the scene's own variation back. Not a tag: Godot's BBCode `[font=…]`
  already names a font file inside the text.

## Tags

Look and colour are Godot's BBCode (`[color]`, `[b]`, `[font_size]`, `[img]`,
`[wave]`…). The engine adds its own tags, taken out before the text reaches
the label and acted on when writing reaches them:

| Tag | Effect |
|---|---|
| `[page]` | a new page here |
| `[pause=0.5]` | writing stops for that many seconds |
| `[speed=2]` | letters per second × 2 until the end of the message; `[speed]` alone: back to normal |
| `[speed=60/s]` | 60 letters a second until the end of the message, whatever the player's pace (a line read slowly on purpose); `[speed]` alone: back to the player's |
| `[wait]` | writing stops until the confirm action |
| `[picture=icons/713]`, `[picture=name,dx,dy]` | a picture of the graphics folder written here, as wide as itself: its line keeps its height, the picture drawn whole from the line's top (moved `dx`, `dy` pixels, the text not), over the lines below if taller; writing reaches it as one letter |

- **A picture in a line**: Godot's `[img]` makes its line as tall as the
  picture, pushing the next lines down; `[picture]` leaves the lines where
  the text puts them, so a tall icon can hang over a line the text leaves
  room on. The box writes it as Godot's `[img]` of a picture one pixel tall
  (`message_pictures.gd`, `Hung`), found by the label at a path it holds
  while the message shows. One not found is left out, reported once.
- **Every tag runs once, in order**, however the text is shown.
- The confirm action while writing shows the text up to the next `[wait]`,
  running the tags on the way; `[pause]` is skipped. So does a pace of 0.
- A tag that returns a signal holds writing until it is emitted, and the key
  does nothing meanwhile: a jingle plays to its end.

**A game adds its own**: `Wildgrass.dialogue.add_tag(&"fanfare", _fanfare)`.
The callable gets the tag's value as a `String` (`[fanfare=item]` → `"item"`)
and runs when writing reaches it; if it returns a signal, writing waits for it
(a jingle). A name of Godot's BBCode, or one already taken, is refused. An
unknown tag is left to the label, which shows it, and logged.

`hold_until(signal)`: the message shown does not go on before the signal
comes; the key still finishes writing it (sound's jingles, feature 15, which
adds `[jingle=…]` and `[sound=…]`).

`add_tag(name, callable, true)` declares a tag that **narrates**: a message
holding it is the game's voice, not the character's ("You got a Potion!"), and
shows no speaker, from its first letter, wherever the tag stands; the next
message shows the speaker again. `[give]` (feature 8) is one.

## Questions

`ask(text, choices, options)`. Options: `default` (0), `cancel` (the last
choice; `-1`: cancel does nothing). `cancel` may be the number of choices: an answer of its own, no choice
taken (an event's cancel branch).

- The choices appear once the question's last page is written, against the
  box's right edge: above it, below when the box is at the top.
- Up and down move, with wrap-around; confirm picks; cancel answers
  `cancel`. Only the config's actions do: the Buttons take no keyboard focus,
  the mouse and touch pick with them.
- A choice is a `String`, through `tr()`, or `{"text": …, "disabled": true}`:
  shown, never picked (`choice_refused`).
- The list shows `max_choices` (config) at most, and only as many as fit
  between the box and the edge of the screen; beyond, it scrolls, the
  selection kept in view.

`ask_number(text, options)` asks for a number: options `min` (0), `max` (99),
`default` (`min`), and those of `say()`. The number appears once the question
is written, where the choices would; up and down move it by one, left and
right by ten, wrapping round the range; confirm returns it. Cancel, `close()`,
a warp or a reload return `null`. A `max` below `min` is logged and becomes
`min`. `can_cancel` false: the cancel action does nothing.

**A digit at a time** (`number_by_digit` on the box, Studio's way): the number
has as many places as its highest (or its lowest) has figures, the units
chosen first; left and right choose another place, held within the number
and never repeating while held; up and down add or take away one of the chosen
place (10 on the tens), repeating, the number held within its range, never
wrapping. `can_cancel` false: the cancel action puts the default back. The
engine's box writes each place in a `Label` of the `Number/Digits` row (its
one `Label` the model), 0 before the first figure, the chosen one in
`chosen_digit_color`; a game's box draws it its own way (`_show_number()`,
`_place_number()`). A range going below 0 is entered whole, logged.

## Talking to what you face

The player's input reads one more action, `interact` (`ui_accept` by
default, in the `movement` config). Pressed while the player stands still,
the engine looks at the cell faced, on the player's level:

1. **A `WgInteractable`** covering it, on that level, found by global
   position; one inside a walker is that walker, on the cell it ends on (the
   one it walks into, mid-step). Its `_interact(walker)`
   runs; the player reads no input until it returns, the interactable is
   freed, or a warp, a reload or back to the title happens; crossing a seam
   keeps it waiting.
2. **A counter**: tile data `counter` on that cell → the cell beyond is looked
   at instead (a nurse behind her desk).
3. **Tile data `message`** (`String`): said as is. Every bookshelf of a
   TileSet says the same thing without an object per shelf.
4. Then, in every case, the filter hook `interact(handled, cell, walker)`: a
   game adds surfing on the water faced, say.

Tile data is read as `Wildgrass.tiles.data()` reads it: the top tile that
sets it, whatever the level; `covers` hides what a deck covers.

The cells faced are `Wildgrass.walkers.faced_cells(walker)`: the one in
front, then the one past it when that one is a counter. Events read the
action key through it too (feature 21): one rule for what the player faces.

`Wildgrass.walkers.interact(walker)` does the same for any walker;
`Wildgrass.walkers.is_busy(walker)` is true while an interaction holds it.

`WgInteractable` (`Node2D`), placed on its cell:

| Field | Default | |
|---|---|---|
| `size` | `(1, 1)` | cells covered, from its own |
| `level` | `0` | inside a walker: the walker's |
| `sides` | all | the directions the player may face while talking to it (`Up` alone: read from below) |
| `blocks` | `false` | blocks its cells to walkers (an item on the ground, feature 8) |

Signal `interacted(walker)`. By default it blocks nothing: what is drawn
blocks through the TileSet, a sign included. One inside a walker never blocks
by itself.

`WgSign` extends it: `text` (multiline, `[page]` inside), said with
`style = "sign"` and `walk_away`. Anything else (a clock that tells the time,
a television) is a game's subclass overriding `_interact()`.

## Config

`config/dialogue.json`:

```json
{
	"letters_per_second": 50,
	"advance": "page",
	"scroll_speed": 60,
	"max_choices": 6,
	"actions": { "confirm": "ui_accept", "cancel": "ui_cancel", "up": "ui_up", "down": "ui_down", "left": "ui_left", "right": "ui_right" },
	"repeating": ["up", "down", "left", "right"],
	"repeat_delay": 0.35,
	"repeat_interval": 0.11,
	"frames": [{ "style": "", "name": "Plain" }, { "style": "gold", "name": "Gold" }],
	"colors": ["#ffffff", "#ff0000"]
}
```

`colors` are the game's text colors by number (`#rrggbb`): what a game
calls by its number, as a Studio project's `\c[n]` (its palette, which the
Studio importer writes there). One that is not a color is logged and shown
white.

`frames` lists the frames the player may pick in the options (feature 10):
a `style` and its name; a frame with no style is logged and dropped.

A key of `repeating` held on a screen (any screen: the box's choices, the
menu, the bag, the options…) goes again after `repeat_delay` seconds, then
every `repeat_interval`, keyboard and gamepad alike: a long list runs down.
A key held before the screen opened does not, nor once another screen is on
top; a screen keeps one from repeating by overriding `_repeats(key)` (the
bag's left and right turn one pocket at a time). An unknown key, a negative
delay or an interval not positive is logged and reset.

`scroll_speed` is in pixels per second. A value not positive is logged and
reset; an unknown `advance`, logged, gives `page`.

## Later

- Naming the player or a Pokémon: its own screen, with the new game.
- The money shown beside a shop's question: with the shops, as a tag.
- Text placeholders, the key bound to an action, words that follow the
  player's gender: feature 5. Story variables: feature 7.
- A character turning toward the player it talks to: feature 6.

A screen opened over the open box between two messages: the next message
brings the box back on top, where it is read (feature 29's move teaching
opens its screen between two questions).

## Tests

Box, maps, TileSets and interactables are built by the tests; time is advanced
by hand and input simulated with Godot's input actions.
Covered: letter by letter, showing and ending with the key, the box kept
between messages and closed after the last, pages as the label lays them out,
the last page's scroll, `[page]` in both modes, scrolling line by line, each
tag, tags run once in order when skipped, a tag that holds writing, a pace of
0, tags a game cannot take, unknown tags, `tr()` then the hook and its
options, escaping, speaker, portrait, style and its default, places, a game's
own box, `auto`, `hold`, `walk_away`, another box screen, messages cut by
`close()`, a freed box or a warp, a seam that keeps the box, the box kept
between conversations (hidden, stopped, no node out of the tree) and opened
again, the fades (what fades in and what shows at once, the box going while
the player waits, a message bringing it back, `close()` at once), another box scene replacing it, a click, option
and config errors, missing actions; choices shown once written, the default,
moving round, cancel and its values, `confirm()`, disabled choices, the mouse,
only the config's actions, scrolling and fitting the screen, placing,
questions cut short or whose box cannot open, wrong questions; tags that
narrate and the speaker shown again after, `locked`, the next message's
options (adding up, winning, gone after it, a question's), `skip` (once
written, no arrow, a pause first, held or not and no hold left, its pages
waiting), a message's own values
and the placeholders they hold; numbers shown once written, moving round their
range, cancelled or cut short, placed against the frame, a bad range; a number
a digit at a time: its places, the chosen one moved and held, the number held in
its range, cancel giving null or the default back, left and right not
repeating, its places made again for another number, a range below 0 entered
whole; the money beside the box, at the top right, its words and amount, `[money]`,
hidden by the next message, fading in; an inset at the text's corner, the
lines counted beside it, hidden with the text's own style again by the next
message, named in the words, wrongly asked, fading in; portraits named in the words, several,
each at its x (from the right if negative), opacity and mirror, the next
message's own only, as options (one picture by its name, a list of several, a copy made
once), each fading in its opacity kept, wrong ones logged and left out;
reading a sign,
the player held, the key that ends a sign, walking away, sides, size and
level, an interactable in a walker, counters, tile messages, the interact
hook, an interaction ended by its end, a freed target or a warp, a seam that
keeps it.
