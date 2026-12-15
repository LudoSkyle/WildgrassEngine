# Life on the maps: what is left

The rest is built and stated in [the spec](../spec/moving.md); the original design is [archived](archive/18-map-life.md).

## Surfing and bikes

They come with their features.

## Studio's tile system tags as tile data

Studio's ground tags name the reference's particles (`step_particle`), as
its grass, puddles, sand and the rest do: see [the spec](../spec/event-scripts.md),
SCR-082. Two are left:

- **Snow.** The reference leaves snow's prints even on a bike, sand's not.
  The engine's bike turns `prints` off, so snow waits for `prints` to be
  the reference's `can_make_footprint` alone, sand naming the bike itself.
  The engine's tall grass and footprints then become ground particles too.
- **Reflections.** The reference draws a walker's reflection under the
  tiles, seen through the water's clear pixels, for the player unless a
  switch turns it off, and for an event named `[reflection=on]`. The
  engine's `reflects` learns to draw it so.

## Pixel sizes for cells other than 16 px

These still assume cells of 16 px: the walker's `ground_offset` (8), the
oval drawn when the footprints have no picture (3 × 4), and the flyer's
`lift` (14) and `shadow_offset` (6). Until then, a game with other cells
sets them itself.
