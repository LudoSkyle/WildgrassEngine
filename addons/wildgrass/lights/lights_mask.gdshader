// The reference's blend of its lights on the map: the map times twice the
// lights' colour less one, kept above 0. White leaves the map as it is;
// mid-grey and darker is black.
shader_type canvas_item;
render_mode blend_mul;

void fragment() {
	COLOR = vec4(clamp(2.0 * texture(TEXTURE, UV).rgb - 1.0, 0.0, 1.0), 1.0);
}
