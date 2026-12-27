class_name PankuModuleEngineTools extends PankuModule

const MAX_LISTED_ORPHANS := 5

var orphan_alert_enabled := false
var orphan_check_interval := 5.0
var orphan_threshold := 0
var _orphan_timer:Timer
var _last_orphan_count := 0

func init_module():
	_orphan_timer = Timer.new()
	_orphan_timer.timeout.connect(check_orphan_nodes)
	add_child(_orphan_timer)

	get_module_opt().count_nodes = load_module_data("count_nodes", false)
	get_module_opt().orphan_node_threshold = load_module_data("orphan_node_threshold", 0)
	get_module_opt().orphan_node_check_interval = load_module_data("orphan_node_check_interval", 5.0)
	get_module_opt().orphan_node_alert = load_module_data("orphan_node_alert", false)
	super.init_module()

func toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	core.notify("Fullscreen: " + str(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN))

func set_time_scale(val:float) -> void:
	Engine.time_scale = val

class ClsCountNodesInTree:
	func calc_children_count(core: PankuConsole, node_path: String) -> int:
		var nd: Node = core.get_tree().current_scene.get_node(node_path)
		return count_all_children(nd)
	func count_all_children(nd: Node) -> int:
		var count: int = nd.get_children().size()
		for child: Node in nd.get_children():
			count += count_all_children(child)
		return count

func get_performance_info(count_nodes:bool) -> String:
	var result = "FPS: %d | Mem: %.2fMB | Objs: %d" % [
		Engine.get_frames_per_second(),
		OS.get_static_memory_usage()/1048576.0,
		Performance.get_monitor(Performance.OBJECT_COUNT)
	]
	if count_nodes:
		var cls_count: ClsCountNodesInTree = ClsCountNodesInTree.new()
		var root_count: int = cls_count.calc_children_count(core, "/root")
		var panku_count: int = cls_count.calc_children_count(core, "/root/Panku")
		result += " | Nodes: %d" % [root_count - panku_count]
	return result

func take_screenshot() -> void:
	var image = core.get_viewport().get_texture().get_image()
	var time = str(int(Time.get_unix_time_from_system() * 1000.0))
	var file_name = "screenshot_%s.png" % time
	var path = "user://".path_join(file_name)
	var real_path = OS.get_user_data_dir().path_join(file_name)
	image.save_png(path)
	core.notify("[b]Screenshot[/b] saved at [color=green][url=%s]%s[/url][/color]" % [real_path, real_path])

func quit() -> void:
	core.get_tree().root.propagate_notification(core.NOTIFICATION_WM_CLOSE_REQUEST)
	core.get_tree().quit()

# Currently godot can't toggle visibility of 2D collision shapes at runtime, this is a workaround.
# See https://github.com/godotengine/godot-proposals/issues/2072
func toggle_2d_collision_shape_visibility() -> void:
	var tree := core.get_tree()
	tree.debug_collisions_hint = not tree.debug_collisions_hint

	# Traverse tree to call queue_redraw on instances of
	# CollisionShape2D and CollisionPolygon2D.
	var node_stack: Array[Node] = [tree.get_root()]
	while not node_stack.is_empty():
		var node: Node = node_stack.pop_back()
		if is_instance_valid(node):
			if node is CollisionShape2D or node is CollisionPolygon2D:
				node.queue_redraw()
			node_stack.append_array(node.get_children())
	core.notify("2D Debug Draw: " + str(tree.debug_collisions_hint))

func reload_current_scene() -> void:
	core.get_tree().reload_current_scene()
	core.notify("Scene reloaded")

func update_orphan_timer() -> void:
	_last_orphan_count = 0
	if orphan_alert_enabled:
		_orphan_timer.start(maxf(orphan_check_interval, 0.5))
	else:
		_orphan_timer.stop()

# Nodes outside of the scene tree are never freed automatically, so a growing number of them is usually a leak.
# Only debug builds count them.
func check_orphan_nodes() -> void:
	var count := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	# don't repeat the same alert over and over
	if count > orphan_threshold and count > _last_orphan_count:
		push_warning("%d orphan nodes detected (%+d)%s" % [count, count - _last_orphan_count, _describe_orphans()])
	_last_orphan_count = count

func _describe_orphans() -> String:
	if not ClassDB.class_has_method("Node", "get_orphan_node_ids"):
		return ""
	var descriptions := PackedStringArray()
	# newest nodes have the highest chance to be the reason of the alert
	var ids:Array = core.call("get_orphan_node_ids")
	ids.reverse()
	for id in ids:
		var node := instance_from_id(id) as Node
		if node == null or node.get_parent() != null:
			continue
		if descriptions.size() == MAX_LISTED_ORPHANS:
			descriptions.append("...")
			break
		var script:Script = node.get_script()
		descriptions.append("%s (%s)" % [
			node.name if node.name != &"" else &"<unnamed>",
			script.resource_path if script and script.resource_path else node.get_class()
		])
	return ": " + ", ".join(descriptions) if descriptions.size() > 0 else ""
