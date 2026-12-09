# Life on the maps: what is left

The rest is built and stated in [the spec](../spec/moving.md); the original design is [archived](archive/18-map-life.md).

## Surfing, bikes, puddles splashing

They come with their features.

## Studio's tile system tags as tile data

The tile importer writes Studio's tall grass, sand and water tags into the
tile data life reads: `front_source` and `rustle` for tall grass,
`footprints` for sand, `reflects` for water. The pictures come from Studio's
`graphics/particles` (`tall-grass`, `floor_print`…). Today an imported
Studio map has none of this data: no grass strip, no prints, no
reflections.

## Pixel sizes for cells other than 16 px

These still assume cells of 16 px: the walker's `ground_offset` (8), the
oval drawn when the footprints have no picture (3 × 4), and the flyer's
`lift` (14) and `shadow_offset` (6). Until then, a game with other cells
sets them itself.
