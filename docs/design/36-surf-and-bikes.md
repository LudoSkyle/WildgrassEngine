# Surfing and the bikes: what is left

The rest is built and stated in [the spec](../spec/riding.md); the original design is [archived](archive/36-surf-and-bikes.md). The fishing sheets were left out of it, for a feature of their own; the swamp's sinking and diving are built ([the spec](../spec/moving.md#the-swamp)).

## The fishing sheets

Fishing, the player takes the `_fish` sheet (`_surf_fish` while surfing),
gets off the bike, and stands 8 pixels lower on foot; its frames play 0
to 2, one every 6 frames, then hold. Leaving, they play back from 3 to 0,
and the player walks or surfs again.

The engine's rods fish (Studio's `enter_in_fishing_state` and
`leave_fishing_state` are kept for its scripts), the player standing as it
is.
