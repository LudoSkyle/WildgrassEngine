## The `berries` config (feature 28): the sheets berry trees show.
class_name WgBerriesConfig
extends WgConfig

## A berry just planted; "" shows nothing.
@export var planted_sheet := ""
## A berry's tree from its sprouting: `{number}` is its item's number
## (`data.number`), `{id}` its id; "" shows nothing.
@export var sheets := ""
