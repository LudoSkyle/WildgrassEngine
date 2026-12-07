## The `summary` config: how a Pokémon's summary (feature 26) shows it.
class_name WgSummaryConfig
extends WgConfig

## Species whose name already says their gender: no sign shown.
@export var gender_in_name: Array[String] = ["nidoranf", "nidoranm"]
## The color of the stat a nature raises, and of the one it lowers.
@export var raised_color := Color(0.95, 0.45, 0.4)
@export var lowered_color := Color(0.45, 0.65, 0.95)
## The contest page (its conditions, its moves' appeal) and the ribbons
## page shown after Moves; never in a battle.
@export var contest_page := false
@export var ribbons_page := false
## The highest a contest condition goes: the contest page's shape reaches
## its edge there.
@export var max_condition := 255
