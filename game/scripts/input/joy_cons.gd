class_name JoyCons
extends Node
## Hält ein linkes und ein rechtes Joy-Con getrennt, damit jede Person eines hat.
## Die Controller-Bibliothek SDL in Godot legt beide sonst zu einem einzigen Controller zusammen. Abstellen lässt sich
## das nur über eine Umgebungsvariable, die sie vor dem ersten Skript liest. Also startet sich das Spiel damit einmal neu.

const SWITCH := "SDL_JOYSTICK_HIDAPI_COMBINE_JOY_CONS"


func _init() -> void:
	if not needs_restart(OS.has_feature("template"), DisplayServer.get_name() == "headless", OS.get_environment(SWITCH)):
		return
	OS.set_environment(SWITCH, "0")
	if OS.create_process(OS.get_executable_path(), arguments(OS.get_cmdline_args(), OS.get_cmdline_user_args())) > 0:
		# Sofort weg, sonst lädt dieses Fenster noch das ganze Titelbild.
		OS.kill(OS.get_process_id())


static func needs_restart(finished_game: bool, headless: bool, setting: String) -> bool:
	return finished_game and not headless and setting.is_empty()


static func arguments(engine: PackedStringArray, own: PackedStringArray) -> PackedStringArray:
	return engine if own.is_empty() else engine + PackedStringArray(["--"]) + own
