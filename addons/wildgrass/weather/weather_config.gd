## The `weather` config (feature 17): where a weather is drawn.
class_name WgWeatherConfig
extends WgConfig

## Drawn on the maps outside only (`WgMap.outside`); false: on every map, as
## a game whose weather falls inside too.
@export var outside_only := true
## How long a zone's own weather takes to come as the player enters it, in
## seconds (TIM-069); 0: at once.
@export var zone_fade_seconds := 0.0
## weather id -> the story flags on while it shows (a Studio project's
## switches 56 to 60, its events reading them); the flags of the other
## weathers are cleared. None by default.
@export var weather_flags: Dictionary = {}
