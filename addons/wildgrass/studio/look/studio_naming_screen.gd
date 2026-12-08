## Studio's naming screen (feature 27, step 9): the engine's naming screen
## (`WgNamingScreen`, feature 24) drawn as the reference draws it, on 320 ×
## 240: the map behind blurred as the pause menu's; a window in the
## `message` skin at (2, 2), 316 × 64, with the character's sheet (its
## first cell) or the Pokémon's icon, its foot at (16, 40) of the window's
## contents, the phrase at (40, 8), a slot every 8 pixels from (40, 24),
## each letter centred in it; a window at (2, 190), 316 × 48, with the hint
## broken in 284 as Studio breaks a long text. Every number is read from
## the reference's code.
class_name WgStudioNamingScreen
extends WgNamingScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const _BlurShader := preload("res://addons/wildgrass/studio/look/studio_blur.gdshader")

## The reference's windows' skin, whatever frame the player picked.
const SKIN := "message"
## The windows: the name's, the hint's.
const WINDOW := Rect2(2, 2, 316, 64)
const HINT := Rect2(2, 190, 316, 48)
## In the name's window's contents: the character's foot, the phrase, the
## first slot; a slot's width, a line's height.
const CHARACTER_AT := Vector2(16, 40)
const PHRASE_AT := Vector2(40, 8)
const SLOTS_AT := Vector2(40, 24)
const SLOT_WIDTH := 8
const LINE := 16

var look: WgStudioLookConfig

var _frame: _Frame


## Reads, as the game starts, the font and skin it draws (foundation:
## Screens).
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	_Look.font(look_config, "0")
	_Look.skin(look_config, SKIN)
	_Look.image(look_config, look_config.skins_folder, "_colors")


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	slot_width = SLOT_WIDTH
	var behind := ColorRect.new()
	behind.name = "Behind"
	behind.set_anchors_preset(Control.PRESET_FULL_RECT)
	behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blur := ShaderMaterial.new()
	blur.shader = _BlurShader
	blur.set_shader_parameter(&"game_size", Vector2(320, 240))
	behind.material = blur
	add_child(behind)
	var window := _window("Window", WINDOW)
	var inside := _inside()
	var shown := TextureRect.new()
	shown.name = "Character"
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.position = inside + CHARACTER_AT
	shown.visible = false
	window.add_child(shown)
	var said := _frame.label(
		window, inside + PHRASE_AT, 0, HORIZONTAL_ALIGNMENT_LEFT, 0, "0", false, LINE
	)
	said.name = "Phrase"
	var holder := Control.new()
	holder.name = "Slots"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = inside + SLOTS_AT
	holder.size = Vector2(0, LINE)
	window.add_child(holder)
	var hint_window := _window("Hint", HINT)
	var width := int(HINT.size.x - inside.x * 2)
	var hint_text := _frame.label(
		hint_window, inside, width, HORIZONTAL_ALIGNMENT_LEFT, 0, "0", true, LINE
	)
	hint_text.name = "Text"
	# Broken into lines by `wrapped`, as the reference breaks them.
	hint_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	for copy: Node in hint_text.get_children():
		(copy as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	super._on_open(args)
	_write(get_node(phrase) as Label, (get_node(phrase) as Label).text)
	_write(hint_text, _Text.wrapped(look, hint_text.text, width))


## A slot: a letter in a box 16 high, centred as the reference centres it.
func _make_slot(index: int, holder: Control) -> Label:
	return _frame.label(
		holder,
		Vector2(index * SLOT_WIDTH, 0),
		SLOT_WIDTH,
		HORIZONTAL_ALIGNMENT_LEFT,
		0,
		"0",
		false,
		LINE
	)


func _refresh() -> void:
	super._refresh()
	for at in _labels.size():
		var slot := _labels[at]
		_write(slot, slot.text)
		slot.position.x = _Text.centred_x(
			at * SLOT_WIDTH, SLOT_WIDTH, _Text.width_of(look, slot.text)
		)


## A window in the reference's skin, its builder's margins round its
## contents.
func _window(window_name: String, area: Rect2) -> Panel:
	var made := Panel.new()
	made.name = window_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.position = area.position
	made.size = area.size
	var skin := _Look.skin(look, SKIN)
	if skin != null:
		made.add_theme_stylebox_override(
			&"panel", _Look.skin_box(skin, _Look.builder_of(SKIN, look.builders))
		)
	add_child(made)
	return made


## Where a window's contents start: its builder's left and top margins.
func _inside() -> Vector2:
	var builder := _Look.builder_of(SKIN, look.builders)
	return Vector2(builder[4], builder[5])


func _write(written: Label, text: String) -> void:
	written.text = text
	_Look.follow_shadow(written)
