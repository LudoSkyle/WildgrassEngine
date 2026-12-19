## The `controls` config (feature 44): whether the engine gives the game its
## joypad buttons.
class_name WgControlsConfig
extends WgConfig

## True: as the engine starts, each action gets the joypad buttons it lacks
## (`pad_defaults.gd`), and `menu`, `run` and the PC's L, R, L2 and R2 are
## made if missing. False: the input map is the game's alone.
@export var joypad := true
