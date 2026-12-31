extends TestCase


func test_jolt_is_active() -> void:
	check_eq(ProjectSettings.get_setting("physics/3d/physics_engine"), "Jolt Physics")


## Das Modul verlor jedes Bild Speicher, bis das Spiel abstürzte.
func test_no_native_module() -> void:
	check(not ClassDB.class_exists("EffekseerEmitter3D"), "Effekseer ist wieder da")
