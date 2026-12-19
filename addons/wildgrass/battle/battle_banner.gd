## The banner of an ability or a held item on the battle screen (feature
## 33, step 6): its Pokémon's name over the ability's or the item's, in its
## `Text` label. The screen shows it by its Pokémon's place and slides it
## (`battle_screen_banner.gd`); a look draws it its own way.
class_name WgBattleBanner
extends Panel

const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

@export var text_label: NodePath = ^"Text"
## The game's words: its Pokémon's name in the language read (the screen's).
var texts: _Texts


## Shows `battler`'s ability or item, named `what`: its name in the
## language read.
func write(battler: WgBattler, what: String) -> void:
	var text := get_node_or_null(text_label) as Label
	if text != null:
		var named := battler.name()
		text.text = "%s\n%s" % [texts.label(named) if texts != null else named, what]


## Moved to `x` on its way in or out.
func slide_to(x: float) -> void:
	position.x = x
