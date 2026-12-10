## The third and fourth games' wild transitions over the map (feature 33,
## step 9), as the reference's: the map cut in lines (or bands of lines),
## the even ones going left and the odd ones right, the screen's width,
## over `transitions/black_screen`. A shader reads the map drawn under it
## and shifts each line its way; where a line has gone, its picture.
extends TextureRect

## The screen, its lines.
const SCREEN := Vector2(320, 240)
const SPLIT_SHADER := """
shader_type canvas_item;
uniform sampler2D map : hint_screen_texture, filter_nearest;
uniform float lines = 240.0;
uniform int band = 1;
uniform float shift = 0.0;
void fragment() {
	int line = int(floor(UV.y * lines));
	float way = (line / band) % 2 == 0 ? -1.0 : 1.0;
	float from = SCREEN_UV.x - way * shift;
	if (from >= 0.0 && from <= 1.0) {
		COLOR = texture(map, vec2(from, SCREEN_UV.y));
	}
}
"""


## Over the screen, its lines in bands of `band`, over `black` (none:
## plain black).
func setup(band: int, black: Texture2D) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if black == null:
		var plain := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		plain.fill(Color.BLACK)
		black = ImageTexture.create_from_image(plain)
	texture = black
	size = SCREEN
	var shader := Shader.new()
	shader.code = SPLIT_SHADER
	var made := ShaderMaterial.new()
	made.shader = shader
	made.set_shader_parameter(&"lines", SCREEN.y)
	made.set_shader_parameter(&"band", band)
	material = made


## The lines `at` of their way out, 0 to 1 of the screen's width.
func show_at(at: float) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"shift", at)
