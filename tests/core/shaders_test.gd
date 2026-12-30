extends GdUnitTestSuite

## Tests draw nothing: the shaders' own text is read.
const SHADERS := 20


## In a fragment, `COLOR` holds the texture's colour already: a shader that
## reads both multiplies each colour by itself, and the picture is too dark.
func test_no_shader_counts_its_texture_twice() -> void:
	var found: Array[String] = []
	var read := 0
	for path: String in _files("res://addons/wildgrass/"):
		if path.get_extension() not in ["gd", "gdshader"]:
			continue
		var text := FileAccess.get_file_as_string(path)
		for shader: String in text.split("shader_type canvas_item").slice(1):
			read += 1
			if _counts_twice(shader.get_slice('"""', 0)):
				found.append(path.get_file())
	assert_array(found).is_empty()
	assert_int(read).is_greater_equal(SHADERS)


func test_a_shader_that_counts_its_texture_twice_is_seen() -> void:
	var twice: Array[String] = [
		"void fragment() {\n\tCOLOR = texture(TEXTURE, UV) * COLOR;\n}",
		"void fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tCOLOR = vec4(c.rgb, COLOR.a);\n}",
		"void fragment() {\n\tCOLOR *= texture(TEXTURE, UV);\n}",
	]
	for shader in twice:
		assert_bool(_counts_twice(shader)).override_failure_message(shader).is_true()
	var once: Array[String] = [
		"void fragment() {\n\t// COLOR has it.\n\tCOLOR = texture(TEXTURE, UV);\n}",
		"void fragment() {\n\tCOLOR.rgb = mix(COLOR.rgb, vec3(1.0), white);\n}",
		"void vertex() {\n\ts = COLOR;\n}\nvoid fragment() {\n\tCOLOR = texture(TEXTURE, UV);\n}",
		"void fragment() {\n\tCOLOR = texture(TEXTURE, at);\n\tCOLOR.a = COLOR.a * 0.5;\n}",
	]
	for shader in once:
		assert_bool(_counts_twice(shader)).override_failure_message(shader).is_false()


## Whether a shader's fragment reads its texture at its own place and
## `COLOR` both; elsewhere in the texture (a mosaic) is another colour.
static func _counts_twice(shader: String) -> bool:
	var comments := RegEx.create_from_string("//[^\\n]*")
	var written := RegEx.create_from_string("\\bCOLOR(\\.\\w+)?\\s*=(?!=)")
	var kept := RegEx.create_from_string("\\bCOLOR\\b")
	var fragment := comments.sub(shader, "", true).get_slice("void fragment()", 1)
	if not fragment.contains("texture(TEXTURE, UV)"):
		return false
	return kept.search(written.sub(fragment, "", true)) != null


static func _files(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		found.append(folder + file)
	for sub in DirAccess.get_directories_at(folder):
		found.append_array(_files(folder + sub + "/"))
	return found
