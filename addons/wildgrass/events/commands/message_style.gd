## The frame the lists' messages show in from now on (the events'
## `message_style`, the box's `MessageFrame_<style>`), until changed; empty
## gives the player's frame back. Messages shown without their frame
## (`WgEventTextOptions`) keep none.
class_name WgEventMessageStyle
extends WgEventCommand

## The frame's style; empty for the player's.
@export var style := ""


func run(running: _Run) -> bool:
	running.events.message_style = style
	return true
