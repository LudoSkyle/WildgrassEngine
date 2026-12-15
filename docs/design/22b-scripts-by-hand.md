# Studio's scripts written by hand: what is left

The rest is built and stated in [the spec](../spec/event-scripts.md); the original design is [archived](archive/22b-scripts-by-hand.md).

## Reading a written file at play time

Today a written file (`res://studio/scripts/<hash>.gd`) is copied into its
event at import: after editing it, the developer imports again (about 10
minutes for the sample's maps). Proposed as its own change: the event reads
the file at play time, so that no import is needed after an edit.

## Where a script is used

A file to write (`res://studio/scripts/to_translate/<hash>.gd`) could list,
under its quoted Ruby, each map, event and page (or common event) that uses
it, so the developer knows what it does in the game. Decided so far:

- written only on a full import (a one-map import would shorten the list);
- rewritten while its function is still `pass` or `return false`, the rule
  that already rewrites the files nobody wrote in;
- extra work beyond the translator's removal: it can wait.

## `gm.set_data`: what it does not draw yet

`gm.data` and `gm.set_data` are built (STU-133 to STU-136): an id set
turns the cell's pictures, passage and tags, enough for the sample's soot
floor. A known gap, told when met (STU-135), where the reference draws any
id whole:

- a new id of another priority: its picture stays on the old priority's
  layer. Drawing it would need the layer of that priority for the Tiled
  layer it comes from, made if the import made none;
- an id the map does not use: Studio lists only the tiles its cells use,
  so the import knows nothing of it. Reading the map's tileset picture the
  reference builds would be a second way of drawing, refused;
- more pictures than the old, or an old picture no layer shows any more:
  no layer is known to draw the rest on;
- a system tag a bridge's layer gives: the bridge's tag is left.
