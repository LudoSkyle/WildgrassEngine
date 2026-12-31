## What a gift held, drawn as Studio draws it: four places on two rows, each
## `mystery_gift/win_gift` with the picture, how many and the name. The page's
## number, which the reference does not show, is under them on the right.
extends WgMysteryGiftContents

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

const PLACES: Array[Vector2] = [Vector2(3, 1), Vector2(137, 1), Vector2(3, 36), Vector2(137, 36)]
const PLACE := "mystery_gift/win_gift"
const ICON_AT := Vector2(1, 1)
const ICON_SIZE := Vector2(32, 32)
const COUNT_BOX := Rect2i(35, 3, 92, 10)
const NAME_BOX := Rect2i(34, 17, 92, 10)
const COUNT_COLOR := 10
const NAME_COLOR := 24
const MARK_BOX := Rect2i(205, 68, 62, 14)
const MARK_COLOR := 9

## Given before `show_gift()`.
var frame: _Frame


func refresh() -> void:
	super.refresh()
	_Frame.follow_shadow_of(_mark)


func _make_mark() -> Label:
	return _words(self, MARK_BOX, MARK_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)


func _make_slot(slot: int) -> Control:
	var made := frame.sprite(self, PLACE, PLACES[slot])
	made.name = "Slot%d" % slot
	var icon := frame.sprite(made, "", ICON_AT)
	icon.name = "Icon"
	icon.size = ICON_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_words(made, COUNT_BOX, COUNT_COLOR).name = "Count"
	_words(made, NAME_BOX, NAME_COLOR).name = "Name"
	return made


func _fill(slot: Control, thing: Dictionary) -> void:
	super._fill(slot, thing)
	for part: NodePath in [^"Count", ^"Name"]:
		_Frame.follow_shadow_of(slot.get_node(part))


func _words(parent: Control, box: Rect2i, color: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return frame.label(parent, box.position, box.size.x, align, color, "0", false, box.size.y)
