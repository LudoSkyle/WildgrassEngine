## Studio's big text (`\^`, feature 27) drawn where the reference draws it:
## its letters `drop` pixels lower than Godot's line puts them, the lines
## kept. The Studio box marks a message's text in its font 1's size with
## its tag and sets `drop` for its fonts.
extends RichTextEffect

## The tag, read by the box as a custom effect's.
var bbcode := "studio_big"
## Pixels the letters go down.
var drop := 0.0


func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	char_fx.offset.y += drop
	return true
