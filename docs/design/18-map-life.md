# Life on the maps: what is left

The rest is built and stated in [the spec](../spec/moving.md); the original design is [archived](archive/18-map-life.md).

## Surfing and bikes

They come with their features.

## Pixel sizes for cells other than 16 px

These still assume cells of 16 px: the walker's `ground_offset` (8) and
the flyer's `lift` (14) and `shadow_offset` (6). Until then, a game with
other cells sets them itself. The engine's own prints are drawn for the
map's cells already.
