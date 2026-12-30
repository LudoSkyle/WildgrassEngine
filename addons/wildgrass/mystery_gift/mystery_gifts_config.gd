## The `mystery_gifts` config: the gifts of the game's own files. None by
## default: a game that sets nothing gives nothing.
class_name WgMysteryGiftsConfig
extends WgConfig

## The game's gifts, each `{giftId, title, items, creatures, eggs, code}`:
## one that is wrong is logged and left out, the others kept. `code` is the
## fingerprint `make_code.gd` gives, never the code itself.
@export var gifts: Array = []
