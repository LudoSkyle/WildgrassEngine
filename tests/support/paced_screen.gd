## A screen whose down key, held, goes again at a pace of its own: after
## 0.2 s, then every 0.05 s (`_repeat_pace()`); the others at the config's.
extends WgScreen

## The keys taken, by name, in order.
var taken: Array[String] = []


func _on_input(event: InputEvent) -> bool:
	for key: String in ["up", "down"]:
		if services.dialogue.is_action(event, key):
			taken.append(key)
			return true
	return false


func _repeat_pace(key: String) -> Vector2:
	return Vector2(0.2, 0.05) if key == "down" else super._repeat_pace(key)
