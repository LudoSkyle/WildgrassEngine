## How the next message shows, for it alone (the dialogue's
## `next_message()`): its frame, its speaker's frame, and whether it goes on
## by itself once written. Messages shown without their frame
## (`WgEventTextOptions`) keep none. One message at a time: while another
## list's message is under way, it waits its turn.
class_name WgEventMessageWindow
extends WgEventCommand

## The frame's style (the box's `MessageFrame_<style>`); empty for the
## message's own.
@export var style := ""
## The speaker's frame (`MessageSpeaker_<style>`); empty for the message's own.
@export var speaker_style := ""
## Goes on once written, without the key: a message that needs no reading.
@export var skip := false


func run(running: _Run) -> bool:
	if running.message_busy():
		return false
	var dialogue: WgDialogueService = running.events.dialogue
	if dialogue == null:
		return true
	var options := {}
	if not style.is_empty() and running.events.message_frame:
		options["style"] = style
	if not speaker_style.is_empty():
		options["speaker_style"] = speaker_style
	if skip:
		options["skip"] = true
	dialogue.next_message(options)
	return true
