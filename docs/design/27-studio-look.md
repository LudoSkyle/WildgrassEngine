# Studio look: what is left

The rest is built and stated in the spec ([Studio look](../spec/studio-look.md), [Studio screens](../spec/studio-screens.md)); the original design is [archived](archive/27-studio-look.md).

## The mouse on Studio's screens

The bag, the party, the summary, the options, the Pokédex (its list and
entry), saving and loading take keys only: the look lays its lists and
cards over the engine's controls with the mouse ignored. The reference's
take a click: the options' quit key, the Pokédex's buttons, the save
screens' cards and keys. Each should take it as the pause menu does, on
the look's own buttons and cards.

## The bag

- **The shop's price**: the engine has no shop yet. With the shops.
- **A locked bag's counts**: the reference's locked bag reads every count
  as 0 (an engine part, feature 8).

## The number asked: a shop's cost

The money a shop's count costs, beside the number: `numin_bg`'s last part.
With the shops.

## The pause menu: the trainer card

The reference's menu has a trainer card entry; the engine gives none, and
there is no trainer card screen to open. With the trainer card.

## The options: `battle_animation`

The reference's battle animation option, hidden while the engine's
battles have nothing it sets (feature 10). Shown, in Studio's order, once
they have.

## The Pokédex

- **The habitat and the world map**: the reference's first key on the
  entry, greyed until a world map exists.
- **Imperial units**, which the reference writes when the weight's text
  does not end in kilograms.

## The summary: an egg's memo

Studio's picture breaks an egg's last text a word early ("… qui va en" /
"sortir ? Ça va mettre du temps.", with 285 of 320 pixels used), which no
width of the reference's rule explains. The look breaks it at the width.
Left until the reference's rule for it is found.

## The box's fade-out and the events

An event goes on as the box fades away (`say()` has returned); the
reference's waits the 5 frames (255 / 2880 s, 0.089 s): a character the
next command moves starts 5 frames sooner here. Waiting there is the
events' to do, not the box's.

## Crossfades not yet the reference's

- **The menu ended by its entry** (saved, the language changed, a move
  used on the map): the reference's bare transition there has a length
  its native code sets, not read; here the 8 ticks of coming back. To
  measure on a burst of Studio's screen.
- **The evolution**: after a battle, the reference keeps the battle from
  fading back between two evolutions; here the evolution opens at once.
- **The Pokédex's entry opened by an event**: a screen of its own there,
  16 ticks; here at once.

## Not yet checked against Studio's pictures

Built from the reference's code, no picture of Studio's taken yet:

- the 16 ticks into and out of a screen over the map (no burst taken);
- the frame until changed (`m_22`, the stone's puzzle and the arena);
- pictures in the text (`\img`);
- big text (`\^`): its letters' place and the pixel its text width moves
  the next text back.
