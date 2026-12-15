# Surfing and the bikes: what is left

The rest is built and stated in [the spec](../spec/riding.md); the original design is [archived](archive/36-surf-and-bikes.md). Diving was left out of it, for a feature of its own; the swamp's sinking ([the spec](../spec/moving.md#the-swamp)) and the fishing pose ([the spec](../spec/studio.md)) are built.

## Diving

Surfing over an under-water tag, confirm with no event there runs common
event 29 (`DIVE`); so does the check before a step, standing on the sea or
under water with terrain tag 6. Studio's event 29 is an empty
placeholder.

The engine imports under water as water (a swimmer surfs over it); nothing
asks to dive.
