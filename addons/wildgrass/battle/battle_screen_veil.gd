## The terrain's veil on the battle screen (feature 47): a picture over
## the background and under the Pokémon, from the screen's top left,
## fading in as its terrain starts and out as it ends, on the screen's
## clock, the battle not waiting for it; as the reference's.
extends RefCounted

## How long it fades in or out, in seconds, as the reference's.
const FADE := 0.3

## The veil, made at its first terrain.
var sprite: Sprite2D

var _screen: WeakRef
## The opacity it fades to.
var _to := 0.0


func _init(screen: WgBattleScreen) -> void:
	_screen = weakref(screen)


## Shows `texture` from nothing, in place of any other at once (a terrain
## in place of another); null: the one shown fades out.
func fade(texture: Texture2D) -> void:
	var screen := _screen.get_ref() as WgBattleScreen
	if screen == null:
		return
	if texture == null:
		_to = 0.0
		return
	if sprite == null:
		_make(screen)
	sprite.texture = texture
	sprite.modulate.a = 0.0
	sprite.visible = true
	_to = 1.0


func _make(screen: WgBattleScreen) -> void:
	sprite = Sprite2D.new()
	sprite.name = "TerrainVeil"
	sprite.centered = false
	screen.add_child(sprite)
	var first := screen.get_child_count() - 1
	for slot in screen.pictures.size():
		var picture := screen._picture(slot)
		if picture != null and picture.get_parent() == screen:
			first = mini(first, picture.get_index())
	screen.move_child(sprite, first)
	screen.ticked.connect(_step)


func _step(seconds: float) -> void:
	if sprite == null:
		return
	var alpha := move_toward(sprite.modulate.a, _to, seconds / FADE)
	sprite.modulate.a = alpha
	sprite.visible = alpha > 0.0
