extends VBoxContainer

signal run_requested(expression:String)

const MonitorGroup:GDScript = preload("./monitor_group_ui.gd")
const group_prefab:PackedScene = preload("./monitor_group_ui.tscn")

@onready var groups_container:Control = $Groups
@onready var add_group_button:Button = $AddGroupButton
@onready var add_button_group_button:Button = $AddButtonGroupButton

func _ready():
	add_group_button.pressed.connect(add_group)
	add_button_group_button.pressed.connect(add_group.bind(true))

func get_expressions_by_group() -> Array:
	var result := []
	for child in groups_container.get_children():
		var group:MonitorGroup = child
		result.append(group.get_expressions())
	return result

func set_results_by_group(results:Array):
	if results.size() > groups_container.get_child_count():
		push_error("unexpected parameters.")
		return
	for i in range(results.size()):
		groups_container.get_child(i).set_results(results[i])

func add_group(is_button_group := false) -> MonitorGroup:
	var group_ui:Node = group_prefab.instantiate()
	if is_button_group:
		group_ui.make_button_group()
	groups_container.add_child(group_ui)
	group_ui.run_requested.connect(func(expression:String): run_requested.emit(expression))
	group_ui.group_move_up.connect(
		func():
			groups_container.move_child(group_ui, group_ui.get_index() - 1)
	)
	group_ui.group_move_down.connect(
		func():
			groups_container.move_child(group_ui, group_ui.get_index() + 1)
	)
	return group_ui

func get_persistent_data() -> Array:
	var data := []
	for child in groups_container.get_children():
		data.append(child.get_persistent_data())
	return data

func load_persistent_data(data:Array):
	for child in groups_container.get_children():
		groups_container.remove_child(child)
		child.queue_free()
	for group_data in data:
		var group_ui = add_group(group_data.get("type", "") == MonitorGroup.TYPE_BUTTONS)
		group_ui.load_persistent_data(group_data)
