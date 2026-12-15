## A trainer of the game's data as Studio's scripts read it
## (`data_trainer(n)`): its name and its class, in the language shown. The
## Studio layer's.
extends RefCounted

## Its name ("Joey"); empty for a trainer unknown.
var name: String:
	get:
		return _text(_trainer.name if _trainer != null else "")

## Its class ("Youngster"), Studio's `class_name`, a word GDScript keeps for
## itself; empty for a trainer unknown.
var trainer_class: String:
	get:
		return _text(_trainer.title if _trainer != null else "")

var _trainer: WgTrainer
var _texts: WeakRef


func _init(trainer: WgTrainer, texts: WgTextsService) -> void:
	_trainer = trainer
	_texts = weakref(texts)


## `key` in the language shown: a text key, or words.
func _text(key: String) -> String:
	var texts: WgTextsService = _texts.get_ref()
	return texts.label(key) if texts != null else key
