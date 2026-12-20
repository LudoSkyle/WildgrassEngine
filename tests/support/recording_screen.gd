## A screen that records what the engine calls on it.
extends WgScreen

var opened_with: Dictionary = {}
var close_calls := 0
var inputs: Array[InputEvent] = []
## True: every key taken without the engine's sound.
var quiet := false
## False: no key taken; `through`, those let through to the one beneath.
var takes := true
var through := false
## True: the pointer's right button and wheel are its keys.
var pointer_keys := false
## The services it had as it entered the tree.
var services_at_ready: WgServices


func _ready() -> void:
	services_at_ready = services


func _on_open(args: Dictionary) -> void:
	opened_with = args


func _on_close() -> void:
	close_calls += 1


func _on_input(event: InputEvent) -> bool:
	inputs.append(event)
	if quiet:
		take_quietly()
	return takes


func _lets_input_through() -> bool:
	return through


func _takes_pointer_keys() -> bool:
	return pointer_keys
