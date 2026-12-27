var _module:PankuModule

const _HELP_toggle = "The good old days"
func toggle() -> void:
	_module.toggle_crt_effect()

const _HELP_set_shader = "Use your own canvas_item shader, pass an empty string to restore the CRT one"
func set_shader(path:String) -> void:
	_module.set_custom_shader(path)
