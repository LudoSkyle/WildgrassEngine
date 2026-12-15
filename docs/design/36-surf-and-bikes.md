# Surfing and the bikes: what is left

The rest is built and stated in [the spec](../spec/riding.md); the original design is [archived](archive/36-surf-and-bikes.md). These two were left out of it, each for a feature of its own; the swamp's sinking is built ([the spec](../spec/moving.md#the-swamp)).

## The fishing sheets

Fishing, the player takes the `_fish` sheet (`_surf_fish` while surfing),
gets off the bike, and stands 8 pixels lower on foot; its frames play 0
to 2, one every 6 frames, then hold. Leaving, they play back from 3 to 0,
and the player walks or surfs again.

The engine's rods fish (Studio's `enter_in_fishing_state` and
`leave_fishing_state` are kept for its scripts), the player standing as it
is.

## Diving

Surfing over an under-water tag, confirm with no event there runs common
event 29 (`DIVE`); so does the check before a step, standing on the sea or
under water with terrain tag 6. Studio's event 29 is an empty
placeholder.

The engine imports under water as water (a swimmer surfs over it); nothing
asks to dive.
