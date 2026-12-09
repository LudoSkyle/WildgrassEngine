# Events: what is left

The rest is built and stated in [the spec](../spec/events.md); the original design is [archived](archive/21-events.md).

## The rest of RPG Maker's commands

The set is meant to be RPG Maker's whole; a command with no class yet is
kept raw, logged once, and the list goes on. Still without a class, by the
design's groups:

- Story: the timer (its condition reads it, and is false while there is
  none), items given or taken (*Change Items*).
- Moving: change map settings.
- Screen: show an animation.
- Game: shop, party and actor changes, call the menu, call the save
  screen, game over, back to the title.

Each is a resource a game edits in the inspector, run by the engine's own
services, and the Studio importer writes it from its code. They come with
the features that do them (the shops, the PC…).

## Seeing the player

Three things of the reference's detections are not built:

- its switch turning every detection off;
- its Safari mode;
- a spotted player made to walk.
