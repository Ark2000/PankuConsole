class_name PankuModuleScreenCrtEffect extends PankuModule

var crt_effect_enabled := false
var crt_effect_layer:CanvasLayer = null

# path of a canvas item shader used instead of the CRT one, empty by default
var custom_shader_path := ""

func init_module():
	custom_shader_path = load_module_data("custom_shader", "")

func toggle_crt_effect():
	crt_effect_enabled = !crt_effect_enabled
	if crt_effect_layer == null:
		crt_effect_layer = preload("./crt_effect_layer.tscn").instantiate()
		core.add_child(crt_effect_layer)
		_apply_shader()
	crt_effect_layer.visible = crt_effect_enabled

# Use a shader from `res://`, `user://` or anywhere on the disk. Pass an empty string to go back to the CRT shader.
func set_custom_shader(path:String):
	path = path.strip_edges()
	if path == custom_shader_path:
		return
	if path != "" and _load_shader(path) == null:
		core.notify("[color=red]Can't use '%s', a canvas_item shader is expected.[/color]" % path)
		return
	custom_shader_path = path
	save_module_data("custom_shader", path)
	if crt_effect_layer != null:
		_apply_shader()

func select_custom_shader():
	var dialog := FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.add_filter("*.gdshader", "Godot shader")
	dialog.file_selected.connect(
		func(path:String):
			set_custom_shader(ProjectSettings.localize_path(path))
			dialog.queue_free()
	)
	dialog.canceled.connect(dialog.queue_free)
	core.add_child(dialog)
	dialog.popup_centered_ratio(0.6)

func _apply_shader():
	var shader:Shader = null
	if custom_shader_path != "":
		shader = _load_shader(custom_shader_path)
		if shader == null:
			core.notify("[color=red]Can't load shader '%s'[/color]" % custom_shader_path)
	if shader == null:
		shader = preload("../../res/shader/crt.gdshader")
	crt_effect_layer.get_node("ColorRect").material.shader = shader

func _load_shader(path:String) -> Shader:
	var shader:Shader = null
	if path.begins_with("res://"):
		if ResourceLoader.exists(path):
			shader = load(path) as Shader
	elif FileAccess.file_exists(path):
		shader = Shader.new()
		shader.code = FileAccess.get_file_as_string(path)
	if shader == null or shader.get_mode() != Shader.MODE_CANVAS_ITEM or shader.code.strip_edges() == "":
		return null
	return shader
