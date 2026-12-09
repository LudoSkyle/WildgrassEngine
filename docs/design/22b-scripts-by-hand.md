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
