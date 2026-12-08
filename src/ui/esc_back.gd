extends Node
## Esc / Android back = the page's "< Back" button. Added by UI.page so every screen behaves the same.

var back := "menu"
var back_args: Dictionary = {}


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		Fx.goto(back, back_args)
