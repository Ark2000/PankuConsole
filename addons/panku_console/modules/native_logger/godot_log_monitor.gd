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
# The second line of `print_debug()`. Locations of errors start with a lowercase "at".
const LOCATION_PREFIX := "   At: "

const Ansi := preload("../../common/ansi.gd")
const EngineLogger := preload("./engine_logger.gd")

var godot_log: FileAccess
var godot_log_path: String

# Null in Godot 4.4 and older, the log file is watched instead.
var _engine_logger: Object


func _ready():
	_engine_logger = EngineLogger.create()
	if _engine_logger != null:
		OS.call("add_logger", _engine_logger)
		_read_previous_logs()
		create_tween().set_loops().tween_callback(_read_engine_logger).set_delay(UPDATE_INTERVAL)
		return

	if not _is_log_enabled():
		push_warning("You have to enable file logging in order to use engine log monitor!")
		return

	godot_log_path = ProjectSettings.get("debug/file_logging/log_path")
	if not FileAccess.file_exists(godot_log_path):
		push_warning("Log file not fount by path " + godot_log_path)
		return

	_start_watching()


func _exit_tree() -> void:
	if _engine_logger != null:
		OS.call("remove_logger", _engine_logger)
		_engine_logger = null


# Logs printed before the console was loaded are only available in the file.
func _read_previous_logs() -> void:
	var path: String = ProjectSettings.get("debug/file_logging/log_path")
	if not _is_log_enabled() or not FileAccess.file_exists(path):
		return
	godot_log = FileAccess.open(path, FileAccess.READ)
	if godot_log == null:
		return
	# the logger view is connected right after this node is ready
	_read_data.call_deferred()
	_close_log_file.call_deferred()


func _close_log_file() -> void:
	godot_log = null


func _read_engine_logger() -> void:
	# `printraw()` doesn't end the line
	var unfinished := ""
	for entry in _engine_logger.take():
		var text: String = entry[1]
		if entry[0] == 1:
			unfinished += text
			if text.ends_with("\n"):
				_emit_info(unfinished)
				unfinished = ""
			continue
		if entry[0] == 2:
			warning_msg_received.emit(text)
		else:
			error_msg_received.emit(text)
	if unfinished != "":
		_emit_info(unfinished)


func _emit_info(message: String) -> void:
	message = message.trim_suffix("\n")
	var location := message.rfind("\n" + LOCATION_PREFIX)
	if location >= 0 and message.find("\n", location + 1) < 0:
		message = _add_location(message.left(location), message.substr(location + 1))
	info_msg_received.emit(Ansi.to_bbcode(message))


func _add_location(message: String, location_line: String) -> String:
	return "%s [color=#a0a0a0](%s)[/color]" % [message, location_line.trim_prefix(LOCATION_PREFIX)]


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
	# a line is emitted after the next one is read, because it may be followed by its location
	var previous = null
	while godot_log.get_position() < godot_log.get_length():
		var new_line = godot_log.get_line()
		if previous != null and new_line.begins_with(LOCATION_PREFIX):
			previous = _add_location(previous, new_line)
			continue
		if new_line.begins_with(IGNORE_PREFIX):
			continue
		if previous != null:
			_emit_line(previous)
		previous = new_line
	if previous != null:
		_emit_line(previous)


func _emit_line(line: String) -> void:
	for prefix in ERROR_MSG_PREFIXES:
		if line.begins_with(prefix):
			error_msg_received.emit(line.trim_prefix(prefix))
			return
	for prefix in WARNING_MSG_PREFIXES:
		if line.begins_with(prefix):
			warning_msg_received.emit(line.trim_prefix(prefix))
			return
	info_msg_received.emit(Ansi.to_bbcode(line))
