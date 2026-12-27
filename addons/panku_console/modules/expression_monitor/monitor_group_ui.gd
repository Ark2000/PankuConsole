extends VBoxContainer

signal group_move_up
signal group_move_down
signal run_requested(expression:String)

const TYPE_BUTTONS := "buttons"

const exp_item_ui_prefab:PackedScene = preload("./expression_item.tscn")
const button_item_ui_prefab:PackedScene = preload("./expression_button_item.tscn")
const play_icon:Texture2D = preload("res://addons/panku_console/res/icons2/play-1001-svgrepo-com.svg")
const pause_icon:Texture2D = preload("res://addons/panku_console/res/icons2/pause-1010-svgrepo-com.svg")
const expand_icon:Texture2D = preload("res://addons/panku_console/res/icons2/chevron_right.svg")
const collapse_icon:Texture2D = preload("res://addons/panku_console/res/icons2/expand_more.svg")

# A button group runs its expressions on click instead of monitoring them.
var is_button_group := false

@onready var group_toggle_button:Button = $GroupManager/ToggleButton
@onready var rename_line_edit:LineEdit = $GroupManager/RenameLineEdit
@onready var state_control_button:PankuButton = $GroupManager/StateControlButton
@onready var rename_button:PankuButton = $GroupManager/RenameButton
@onready var confirm_rename_button:PankuButton = $GroupManager/ConfirmRenameButton
@onready var cancel_rename_button:PankuButton = $GroupManager/CancelRenameButton
@onready var move_up_button:PankuButton = $GroupManager/MoveUpButton
@onready var move_down_button:PankuButton = $GroupManager/MoveDownButton

@onready var exp_body_container:Control = $PanelContainer
@onready var exp_container:Control = $PanelContainer/VBoxContainer/ExpressionContainer
@onready var add_exp_button:Button = $PanelContainer/VBoxContainer/AddNewExpressionButton
@onready var remove_this_group_button:PankuButton = $GroupManager/RemoveButton

@onready var normal_ui_group:Array = [
	group_toggle_button, 
	state_control_button,
	rename_button
]

@onready var edit_ui_group:Array = [
	rename_line_edit,
	confirm_rename_button,
	cancel_rename_button,
	move_up_button,
	move_down_button,
	remove_this_group_button
]

func _ready():
	edit_ui_group.map(func(item): item.hide())
	normal_ui_group.map(func(item): item.show())
	exp_body_container.hide()

	group_toggle_button.toggle_mode = true
	group_toggle_button.button_pressed = false
	group_toggle_button.toggled.connect(
		func(button_pressed:bool):
			exp_body_container.visible = button_pressed
			group_toggle_button.icon = collapse_icon if button_pressed else expand_icon
	)

	add_exp_button.pressed.connect(
		func():
			if is_button_group:
				_add_button_item()
			else:
				exp_container.add_child(exp_item_ui_prefab.instantiate())
	)
	
	state_control_button.button.toggle_mode = true
	state_control_button.button.button_pressed = false
	state_control_button.button.toggled.connect(
		func(button_pressed:bool):
			state_control_button.icon = pause_icon if button_pressed else play_icon
	)

	rename_button.pressed.connect(
		func():
			edit_ui_group.map(func(item): item.show())
			normal_ui_group.map(func(item): item.hide())
			rename_line_edit.text = group_toggle_button.text
	)
	
	cancel_rename_button.pressed.connect(
		func():
			edit_ui_group.map(func(item): item.hide())
			normal_ui_group.map(func(item): item.show())
	)
	
	confirm_rename_button.pressed.connect(
		func():
			edit_ui_group.map(func(item): item.hide())
			normal_ui_group.map(func(item): item.show())
			group_toggle_button.text = rename_line_edit.text
	)
	
	move_up_button.pressed.connect(
		func():
			group_move_up.emit()
	)
	
	move_down_button.pressed.connect(
		func():
			group_move_down.emit()
	)
	
	remove_this_group_button.pressed.connect(queue_free)
	
	if is_button_group:
		normal_ui_group.erase(state_control_button)
		state_control_button.hide()
		add_exp_button.text = "Add New Button"

	load_persistent_data({
		"group_name": "Unnamed Button Group" if is_button_group else "Unnamed Group",
		"expressions": []
	})

# Call this before the node enters the tree
func make_button_group():
	is_button_group = true

func _add_button_item() -> Node:
	var item = button_item_ui_prefab.instantiate()
	exp_container.add_child(item)
	item.run_requested.connect(func(expression:String): run_requested.emit(expression))
	return item

func get_expressions(show_hidden := false) -> Array:
	# optimization?
	var exps = []
	if is_button_group:
		return exps
	if state_control_button.button.button_pressed or show_hidden:
		for child in exp_container.get_children():
			exps.append(child.get_expr())
	return exps

func set_results(results:Array):
	if results.size() > exp_container.get_child_count():
		push_error("unexpected parameters.")
		return
	for i in range(results.size()):
		var result:String = results[i]
		exp_container.get_child(i).set_result(result)

func get_persistent_data() -> Dictionary:
	if is_button_group:
		return {
			"type": TYPE_BUTTONS,
			"group_name": group_toggle_button.text,
			"expressions": exp_container.get_children().map(func(item): return item.get_data())
		}
	return {
		"group_name": group_toggle_button.text,
		"expressions": get_expressions(true)
	}

func load_persistent_data(data:Dictionary):
	group_toggle_button.text = data["group_name"]
	for child in exp_container.get_children():
		exp_container.remove_child(child)
		child.queue_free()
	for exp in data["expressions"]:
		if is_button_group:
			_add_button_item().load_data(exp)
			continue
		var exp_item = exp_item_ui_prefab.instantiate()
		exp_container.add_child(exp_item)
		exp_item.set_expr(exp)
