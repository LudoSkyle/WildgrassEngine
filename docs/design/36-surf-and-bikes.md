# Surfing and the bikes: what is left

The rest is built and stated in [the spec](../spec/riding.md); the original design is [archived](archive/36-surf-and-bikes.md). These four were left out of it, each for a feature of its own.

## The swamp's sinking

The reference has two swamp tags. On the swamp's border a walker goes
slower (speed 2, where walking is 3) and loses its shadow; the player
takes the `_swamp` sheet, `_swamp_run` when running. In the deep swamp it
goes at speed 1 and sinks: the `_deep_swamp_sinking` sheet plays its
frames 3 to 0, one every 6 frames. Half the time it is then stuck: 4 to 7
presses in a new direction only turn it before it moves again. Leaving the
deep swamp plays the frames 0 to 3, then it walks.

The engine imports both tags (`swamp_border`, `deep_swamp`) and keeps the
bikes off them; a walker crosses them as any ground.

## Puddles splashing

Each step onto a puddle tag pushes the `puddle` particle under the walker,
with its sound (`step_Puddle`), as grass, sand, snow and the pond push
theirs.

The engine imports the tag (`puddle`) and the particle
(`res://particles/puddle.tres`); nothing plays it on a step.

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
