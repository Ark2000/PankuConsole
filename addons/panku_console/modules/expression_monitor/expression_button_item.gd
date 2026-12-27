extends HBoxContainer
# A button that runs an expression, shown in button groups.

signal run_requested(expression:String)

@export var run_btn:Button
@export var edit_btn:PankuButton
@export var remove_btn:PankuButton
@export var name_edit:LineEdit
@export var expr_edit:LineEdit
@export var confirm_btn:PankuButton

func _ready():
	run_btn.pressed.connect(func(): run_requested.emit(expr_edit.text))
	edit_btn.pressed.connect(set_editing.bind(true))
	remove_btn.pressed.connect(queue_free)
	confirm_btn.pressed.connect(set_editing.bind(false))
	name_edit.text_submitted.connect(func(_text:String): set_editing(false))
	expr_edit.text_submitted.connect(func(_text:String): set_editing(false))
	set_editing(true)

func set_editing(editing:bool):
	run_btn.visible = !editing
	edit_btn.visible = !editing
	remove_btn.visible = editing
	name_edit.visible = editing
	expr_edit.visible = editing
	confirm_btn.visible = editing
	run_btn.text = name_edit.text if name_edit.text != "" else expr_edit.text
	run_btn.tooltip_text = expr_edit.text

func get_data() -> Dictionary:
	return {"name": name_edit.text, "expression": expr_edit.text}

func load_data(data:Dictionary):
	name_edit.text = data.get("name", "")
	expr_edit.text = data.get("expression", "")
	set_editing(false)
