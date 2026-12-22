# Feature 52 — Message kits

Message frames with a name plate, buttons, a selector, an arrow and an item
window of their own. The owner approved them on 22/12.

## What a game gets

A message frame may come with a **kit**: its own box, name plate, choices,
selector, arrow and item window. The player picks it in the options like any
other frame. A frame without a kit is drawn as before, so a game that gives
none sees no change.

In a kit's frame:

- The speaker's name is centred on a plate of a minimum width.
- Few choices (3 by default) stand side by side above the box, at the right,
  each a button; left and right move between them, as up and down do. More of
  them, or ones too wide to fit beside the name plate, make a column of the
  same buttons.
- A selector drawn around the chosen button replaces the arrow at its left.
- A rare item received shows in the kit's item window.
- The colours a message names may be replaced by ones that read on the frame.

The other windows drawn in the player's frame (the column menu, the quests'
banner, the debug menu) use the ordinary skin the kit names (`windows`).

## How it reads

The `look` config's `message_kits` maps a frame's skin to its kit: its
builders, gaps, colours and sizes. Its pictures stand beside the skin:
`<skin>.png`, `<skin>_name.png`, `_button`, `_item`, `_selector`, `_arrow`.
Each kit and window is read once and kept with the look.

The game's kits and frames are kept through an import by the extras'
`configs`, `look`.

## Not done

The money and number windows keep Studio's look in every frame.
