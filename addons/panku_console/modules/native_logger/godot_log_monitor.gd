extends Node
#Monitor built-in logs

signal error_msg_received(msg:String)
signal warning_msg_received(msg:String)
signal info_msg_received(msg:String)

const UPDATE_INTERVAL := 0.1
# Godot 4.4 and older print "USER ERROR: " for push_error(), newer versions print "ERROR: ".
# The rest comes from the engine itself, the script runtime and the shader compiler.
const ERROR_MSG_PREFIXES: Array[String] = [
	"USER ERROR: ",
	"ERROR: ",
	"USER SCRIPT ERROR: ",
	"SCRIPT ERROR: ",
	"USER SHADER ERROR: ",
	"SHADER ERROR: ",
]
const WARNING_MSG_PREFIXES: Array[String] = [
	"USER WARNING: ",
	"WARNING: ",
]
#Any logs with three spaces at the beginning will be ignored.
const IGNORE_PREFIX := "   "

var godot_log: FileAccess
var godot_log_path: String


func _ready():
	if not _is_log_enabled():
		push_warning("You have to enable file logging in order to use engine log monitor!")
		return

	godot_log_path = ProjectSettings.get("debug/file_logging/log_path")
	if not FileAccess.file_exists(godot_log_path):
		push_warning("Log file not fount by path " + godot_log_path)
		return

	_start_watching()


func _start_watching() -> void:
	godot_log = FileAccess.open(godot_log_path, FileAccess.READ)
	create_tween().set_loops().tween_callback(_read_data).set_delay(UPDATE_INTERVAL)


func _is_log_enabled() -> bool:

	if ProjectSettings.get("debug/file_logging/enable_file_logging"):
		return true

	# this feels so weird and wrong
	# what about other platforms?
	if OS.has_feature("pc") and ProjectSettings.get("debug/file_logging/enable_file_logging.pc"):
		return true

	return false


func _read_data():
	while godot_log.get_position() < godot_log.get_length():
		var new_line = godot_log.get_line()
		if new_line.begins_with(IGNORE_PREFIX):
			continue
		_emit_line(new_line)


func _emit_line(line: String) -> void:
	for prefix in ERROR_MSG_PREFIXES:
		if line.begins_with(prefix):
			error_msg_received.emit(line.trim_prefix(prefix))
			return
	for prefix in WARNING_MSG_PREFIXES:
		if line.begins_with(prefix):
			warning_msg_received.emit(line.trim_prefix(prefix))
			return
	info_msg_received.emit(line)
