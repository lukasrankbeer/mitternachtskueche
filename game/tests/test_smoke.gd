extends TestCase


func test_jolt_is_active() -> void:
	check_eq(ProjectSettings.get_setting("physics/3d/physics_engine"), "Jolt Physics")


func test_effekseer_is_loaded() -> void:
	check(ClassDB.class_exists("EffekseerEmitter3D"), "Plugin fehlt")
