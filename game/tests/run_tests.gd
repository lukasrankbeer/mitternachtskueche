extends SceneTree
## godot --headless --fixed-fps 60 --path game -s res://tests/run_tests.gd -- [name ...]

const MAX_FRAMES := 60 * 1500


## Laufzeitfehler brechen eine Methode still ab. Ohne diesen Zähler gälte der Test als bestanden.
class ErrorCounter extends Logger:
	var errors: PackedStringArray = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			errors.append("%s:%d %s %s" % [file, line, code, rationale])


class Progress:
	var done := false


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	Settings.use_file("user://test_%d.cfg" % OS.get_process_id())
	var wanted := OS.get_cmdline_user_args()
	# Beim Suchen eines Fehlers: GEDULD=1 bricht einen Test beim ersten Fehler ab.
	var patience := int(OS.get_environment("GEDULD")) if OS.has_environment("GEDULD") else 100000
	var passed := 0
	var failed := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		var short := file.trim_prefix("test_").trim_suffix(".gd")
		if not wanted.is_empty() and not short in wanted:
			continue
		counter.errors.clear()
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			print("FAIL %s: lässt sich nicht laden %s" % [short, counter.errors])
			failed += 1
			continue
		var inherited: Array[String] = []
		if script.get_base_script() != null:
			for method in script.get_base_script().get_script_method_list():
				inherited.append(method.name)
		for method in script.get_script_method_list():
			var title: String = method.name
			if not title.begins_with("test_") or title in inherited:
				continue
			counter.errors.clear()
			paused = false
			var case: TestCase = script.new()
			root.add_child(case)
			var progress := Progress.new()
			_invoke(case, title, progress)
			var waited := 0
			while not progress.done and counter.errors.is_empty() and waited < MAX_FRAMES and case.failures.size() < patience:
				await process_frame
				waited += 1
			var reasons := case.failures.duplicate()
			reasons.append_array(counter.errors)
			if waited >= MAX_FRAMES:
				reasons.append("Zeit abgelaufen")
			if case.checks == 0:
				reasons.append("nichts geprüft")
			if reasons.is_empty():
				passed += 1
			else:
				failed += 1
				print("FAIL %s.%s: %s" % [short, title, " | ".join(reasons)])
			case.queue_free()
			await process_frame
	if failed == 0 and passed > 0:
		print("OK %d" % passed)
	else:
		print("%d bestanden, %d fehlgeschlagen" % [passed, failed])
	quit(0 if failed == 0 and passed > 0 else 1)


func _invoke(case: TestCase, title: String, progress: Progress) -> void:
	await case.call(title)
	progress.done = true
