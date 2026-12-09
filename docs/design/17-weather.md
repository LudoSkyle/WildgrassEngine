# Weather: what is left

The rest is built and stated in [the spec](../spec/time-and-weather.md); the original design is [archived](archive/17-weather.md).

## Fading from one weather to the next

A weather changes at once. The weather command keeps a `seconds` field, for
how long the weather fades in, which nothing reads yet. This comes when a
game asks for it.

## A storm's lightning

This comes when a game asks for it.

## A Studio zone's forced weather

A Studio zone's `forcedWeather` becomes the `weather` of its maps, written
by the map importer: Studio's number as the engine's id (0 `none`, 1
`rain`, 2 `sun`, 3 `sandstorm`, 4 `snow`, 5 `fog`). No code reads `forcedWeather`
today.
