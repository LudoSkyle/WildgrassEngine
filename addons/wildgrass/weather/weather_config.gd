## The `weather` config (feature 17): where a weather is drawn.
class_name WgWeatherConfig
extends WgConfig

## Drawn on the maps outside only (`WgMap.outside`); false: on every map, as
## a game whose weather falls inside too.
@export var outside_only := true
